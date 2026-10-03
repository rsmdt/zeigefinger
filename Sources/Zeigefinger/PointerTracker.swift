import AppKit
import QuartzCore
import ZeigefingerCore

final class PointerTracker: NSObject, @unchecked Sendable {
    struct Target {
        let screenFrame: CGRect
        let highlightLayer: CALayer
        let followingLayers: [CALayer]
        let zoomLayer: CALayer
    }

    private struct Configuration {
        var targets: [Target] = []
        var displayLinks: [CADisplayLink] = []
        var showsHighlight = false
        var zoomLevel: Double?
    }

    private static let movementEvents: NSEvent.EventTypeMask = [
        .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]
    private static let stillFramesBeforeSleep = 30

    private let lock = NSLock()
    private var pendingConfiguration: Configuration?
    private let renderThread: Thread

    private var configuration = Configuration()
    private var activeIndex: Int?
    private var lastLocation: CGPoint?
    private var zoomFocus: [CGPoint?] = []
    private var stillFrames = 0
    private var isAwake = false

    @MainActor private var monitors: [Any] = []

    @MainActor override init() {
        renderThread = Thread {
            RunLoop.current.add(NSMachPort(), forMode: .default)
            while true {
                RunLoop.current.run(mode: .default, before: .distantFuture)
            }
        }
        renderThread.name = "PointerTracker"
        renderThread.qualityOfService = .userInteractive
        super.init()
        renderThread.start()
        installMonitors()
    }

    @MainActor func configure(targets: [Target], screens: [NSScreen], showsHighlight: Bool, zoomLevel: Double?) {
        let displayLinks = screens.map { screen in
            let link = screen.displayLink(target: self, selector: #selector(tick))
            link.isPaused = true
            return link
        }
        lock.withLock {
            pendingConfiguration = Configuration(
                targets: targets,
                displayLinks: displayLinks,
                showsHighlight: showsHighlight,
                zoomLevel: zoomLevel
            )
        }
        perform(#selector(applyPendingConfiguration), on: renderThread, with: nil, waitUntilDone: false)
    }

    @MainActor private func installMonitors() {
        guard monitors.isEmpty else { return }
        if let global = NSEvent.addGlobalMonitorForEvents(matching: Self.movementEvents, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerStartedMoving() }
        }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: Self.movementEvents, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.pointerStartedMoving() }
            return event
        }) {
            monitors.append(local)
        }
    }

    @MainActor private func pointerStartedMoving() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            monitors.forEach(NSEvent.removeMonitor)
            monitors.removeAll()
        }
        perform(#selector(wake), on: renderThread, with: nil, waitUntilDone: false)
    }

    @objc private func applyPendingConfiguration() {
        guard let next = lock.withLock({ pendingConfiguration.take() }) else { return }
        configuration.displayLinks.forEach { $0.invalidate() }
        next.displayLinks.forEach { $0.add(to: .current, forMode: .default) }
        configuration = next
        zoomFocus = Array(repeating: nil, count: next.targets.count)
        isAwake = false
        wake()
    }

    @objc private func wake() {
        guard !isAwake else { return }
        isAwake = true
        stillFrames = 0
        activeIndex = nil
        lastLocation = nil
        tick()
    }

    private func sleep() {
        isAwake = false
        configuration.displayLinks.forEach { $0.isPaused = true }
        DispatchQueue.main.async { [weak self] in self?.installMonitors() }
    }

    @objc private func tick() {
        let location = NSEvent.mouseLocation
        let moved = location != lastLocation
        if moved {
            lastLocation = location
            let index = DisplayCoordinates.indexOfScreen(
                containing: location,
                frames: configuration.targets.map(\.screenFrame)
            )
            if index != activeIndex {
                activeIndex = index
                for (linkIndex, link) in configuration.displayLinks.enumerated() {
                    link.isPaused = linkIndex != index
                }
            }
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if moved {
            render(location)
        }
        let zoomSettling = renderZoom(location)
        CATransaction.commit()
        if moved || zoomSettling {
            stillFrames = 0
        } else {
            stillFrames += 1
            if stillFrames >= Self.stillFramesBeforeSleep { sleep() }
        }
    }

    private func render(_ location: CGPoint) {
        for (index, target) in configuration.targets.enumerated() {
            let localPoint = DisplayCoordinates.localPoint(location, in: target.screenFrame)
            let showsHighlight = configuration.showsHighlight && index == activeIndex
            if target.highlightLayer.isHidden == showsHighlight {
                target.highlightLayer.isHidden = !showsHighlight
            }
            if showsHighlight {
                target.highlightLayer.position = localPoint
            }
            for layer in target.followingLayers where !layer.isHidden {
                layer.position = localPoint
            }
        }
    }

    private func renderZoom(_ location: CGPoint) -> Bool {
        guard let level = configuration.zoomLevel, let index = activeIndex else { return false }
        let target = configuration.targets[index]
        let screenSize = target.screenFrame.size
        let goal = DisplayCoordinates.localPoint(location, in: target.screenFrame)
        let focus = zoomFocus[index].map { ZoomGeometry.smoothed(from: $0, toward: goal) } ?? goal
        zoomFocus[index] = focus
        let source = ZoomGeometry.sourceRect(focus: focus, screenSize: screenSize, level: level)
        target.zoomLayer.contentsRect = ZoomGeometry.unitRect(source, in: screenSize)
        return focus != goal
    }
}
