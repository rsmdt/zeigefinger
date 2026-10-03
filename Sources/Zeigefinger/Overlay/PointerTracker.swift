import AppKit
import QuartzCore
import ZeigefingerCore

final class PointerTracker: NSObject, @unchecked Sendable {
    struct Target {
        let screenFrame: CGRect
        let highlightLayer: CALayer
        let spotlightLayer: CALayer
        let zoomLayer: CALayer
        let fadingLayer: CALayer
    }

    struct Options: Equatable {
        var showsHighlight = false
        var showsSpotlight = false
        var zoomLevel: Double?
        var hiding = HidingSettings()
    }

    private struct TargetSet {
        var targets: [Target] = []
        var displayLinks: [CADisplayLink] = []
    }

    private static let movementEvents: NSEvent.EventTypeMask = [
        .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]
    private static let stillFramesBeforeSleep = 30
    private static let hidingCheckInterval: TimeInterval = 0.2
    private static let fadeDuration: CFTimeInterval = 0.3

    private let lock = NSLock()
    private var pendingTargets: TargetSet?
    private var pendingOptions: Options?
    private let renderThread: Thread

    private var targetSet = TargetSet()
    private var options = Options()
    private var needsRender = false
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

    @MainActor func setTargets(_ targets: [Target], screens: [NSScreen]) {
        let displayLinks = screens.map { screen in
            let link = screen.displayLink(target: self, selector: #selector(tick))
            link.isPaused = true
            return link
        }
        let superseded = lock.withLock {
            defer { pendingTargets = TargetSet(targets: targets, displayLinks: displayLinks) }
            return pendingTargets
        }
        superseded?.displayLinks.forEach { $0.invalidate() }
        perform(#selector(applyPendingTargets), on: renderThread, with: nil, waitUntilDone: false)
    }

    @MainActor func update(_ options: Options) {
        lock.withLock { pendingOptions = options }
        perform(#selector(applyPendingOptions), on: renderThread, with: nil, waitUntilDone: false)
    }

    @MainActor private func installMonitors() {
        guard monitors.isEmpty else { return }
        if let global = NSEvent.addGlobalMonitorForEvents(
            matching: Self.movementEvents,
            handler: { [weak self] _ in
                MainActor.assumeIsolated { self?.pointerStartedMoving() }
            })
        {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(
            matching: Self.movementEvents,
            handler: { [weak self] event in
                MainActor.assumeIsolated { self?.pointerStartedMoving() }
                return event
            })
        {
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

    @objc private func applyPendingTargets() {
        guard let next = lock.withLock({ pendingTargets.take() }) else { return }
        targetSet.displayLinks.forEach { $0.invalidate() }
        next.displayLinks.forEach { $0.add(to: .current, forMode: .default) }
        targetSet = next
        zoomFocus = Array(repeating: nil, count: next.targets.count)
        setFaded(isFaded)
        renderNow()
    }

    @objc private func applyPendingOptions() {
        guard let next = lock.withLock({ pendingOptions.take() }) else { return }
        let highlightTurnedOn = next.showsHighlight && !options.showsHighlight
        options = next
        stopHidingTimer()
        if highlightTurnedOn {
            lastMovementTime = CACurrentMediaTime()
        }
        if isFaded && (highlightTurnedOn || !next.hiding.hidesWhenInactive) {
            setFaded(false)
        }
        renderNow()
    }

    private func renderNow() {
        isAwake = false
        needsRender = true
        wake()
    }

    @objc private func wake() {
        guard !isAwake else { return }
        isAwake = true
        stopHidingTimer()
        stillFrames = 0
        activeIndex = nil
        tick()
    }

    private func sleep() {
        isAwake = false
        targetSet.displayLinks.forEach { $0.isPaused = true }
        DispatchQueue.main.async { [weak self] in self?.installMonitors() }
        startHidingTimer()
    }

    private func startHidingTimer() {
        guard options.hiding.hidesWhenInactive, !isFaded, hidingTimer == nil else { return }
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
        let shouldHide = options.hiding.shouldHide(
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
        for target in targetSet.targets {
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
        }
        let rendersPointer = moved || needsRender || activeIndex == nil
        needsRender = false
        if rendersPointer {
            let index = DisplayCoordinates.indexOfScreen(
                containing: location,
                frames: targetSet.targets.map(\.screenFrame)
            )
            if index != activeIndex {
                activeIndex = index
                for (linkIndex, link) in targetSet.displayLinks.enumerated() {
                    link.isPaused = linkIndex != index
                }
            }
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if rendersPointer {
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
        for (index, target) in targetSet.targets.enumerated() {
            let localPoint = DisplayCoordinates.localPoint(location, in: target.screenFrame)
            let showsHighlight = options.showsHighlight && index == activeIndex
            if target.highlightLayer.isHidden == showsHighlight {
                target.highlightLayer.isHidden = !showsHighlight
            }
            if showsHighlight {
                target.highlightLayer.position = localPoint
            }
            if options.showsSpotlight {
                target.spotlightLayer.position = localPoint
            }
        }
    }

    private func renderZoom(_ location: CGPoint) -> Bool {
        guard let level = options.zoomLevel, let index = activeIndex else { return false }
        let target = targetSet.targets[index]
        let screenSize = target.screenFrame.size
        let goal = DisplayCoordinates.localPoint(location, in: target.screenFrame)
        let focus = zoomFocus[index].map { ZoomGeometry.smoothed(from: $0, toward: goal) } ?? goal
        zoomFocus[index] = focus
        let source = ZoomGeometry.sourceRect(focus: focus, screenSize: screenSize, level: level)
        target.zoomLayer.contentsRect = ZoomGeometry.unitRect(source, in: screenSize)
        return focus != goal
    }
}
