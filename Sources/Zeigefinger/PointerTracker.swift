import AppKit
import QuartzCore
import ZeigefingerCore

final class PointerTracker: NSObject, @unchecked Sendable {
    struct Target {
        let screenFrame: CGRect
        let highlightLayer: CALayer
        let followingLayers: [CALayer]
        let zoomLayer: CALayer
        let fadingLayer: CALayer
    }

    private struct Configuration {
        var targets: [Target] = []
        var displayLinks: [CADisplayLink] = []
        var showsHighlight = false
        var zoomLevel: Double?
        var hiding = HidingSettings()
    }

    private static let movementEvents: NSEvent.EventTypeMask = [
        .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]
    private static let stillFramesBeforeSleep = 30
    private static let hidingCheckInterval: TimeInterval = 0.2
    private static let fadeDuration: CFTimeInterval = 0.3

    private let lock = NSLock()
    private var pendingConfiguration: Configuration?
    private let renderThread: Thread

    private var configuration = Configuration()
    private var activeIndex: Int?
    private var lastLocation: CGPoint?
    private var zoomFocus: [CGPoint?] = []
    private var stillFrames = 0
    private var isAwake = false
    private var lastMovementTime = CACurrentMediaTime()
    private var isFaded = false
    private var hidingTimer: Timer?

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

    @MainActor func configure(
        targets: [Target],
        screens: [NSScreen],
        showsHighlight: Bool,
        zoomLevel: Double?,
        hiding: HidingSettings
    ) {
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
                zoomLevel: zoomLevel,
                hiding: hiding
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
        setFaded(false)
        isAwake = false
        wake()
    }

    @objc private func wake() {
        guard !isAwake else { return }
        isAwake = true
        stopHidingTimer()
        stillFrames = 0
        activeIndex = nil
        lastLocation = nil
        tick()
    }

    private func sleep() {
        isAwake = false
        configuration.displayLinks.forEach { $0.isPaused = true }
        DispatchQueue.main.async { [weak self] in self?.installMonitors() }
        startHidingTimer()
    }

    private func startHidingTimer() {
        guard configuration.hiding.hidesWhenInactive, !isFaded, hidingTimer == nil else { return }
        let timer = Timer(timeInterval: Self.hidingCheckInterval, repeats: true) { [weak self] _ in
            self?.checkHiding()
        }
        RunLoop.current.add(timer, forMode: .default)
        hidingTimer = timer
    }

    private func stopHidingTimer() {
        hidingTimer?.invalidate()
        hidingTimer = nil
    }

    private func checkHiding() {
        let secondsSinceMovement = CACurrentMediaTime() - lastMovementTime
        let shouldHide = configuration.hiding.shouldHide(
            secondsSinceMovement: secondsSinceMovement,
            isTyping: HidingSettings.isTyping(
                secondsSinceKeyPress: KeyboardActivity.secondsSinceKeyPress,
                secondsSinceMovement: secondsSinceMovement,
                secondsSinceOwnShortcut: KeyboardActivity.secondsSinceOwnShortcut
            )
        )
        guard shouldHide else { return }
        stopHidingTimer()
        setFaded(true)
    }

    private func setFaded(_ faded: Bool) {
        isFaded = faded
        CATransaction.begin()
        if faded {
            CATransaction.setAnimationDuration(Self.fadeDuration)
        } else {
            CATransaction.setDisableActions(true)
        }
        for target in configuration.targets {
            target.fadingLayer.opacity = faded ? 0 : 1
        }
        CATransaction.commit()
    }

    @objc private func tick() {
        let location = NSEvent.mouseLocation
        let moved = location != lastLocation
        if moved {
            lastLocation = location
            lastMovementTime = CACurrentMediaTime()
            if isFaded { setFaded(false) }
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
