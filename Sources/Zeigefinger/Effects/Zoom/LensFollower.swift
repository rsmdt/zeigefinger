import AppKit
import QuartzCore
import ZeigefingerCore

@MainActor
final class LensFollower: NSObject {
    struct Target {
        let screen: NSScreen
        let lensView: LensView
    }

    private static let movementEvents: NSEvent.EventTypeMask = [
        .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]
    private static let stillFramesBeforeSleep = 30

    private var targets: [Target] = []
    private var zoom: ZoomSettings?
    private var displayLink: CADisplayLink?
    private var linkedScreenIndex: Int?
    private var lastLocation: CGPoint?
    private var stillFrames = 0
    private var monitors: [Any] = []

    func setTargets(_ targets: [Target]) {
        hideAll()
        self.targets = targets
        applyShape()
        restart()
    }

    func update(_ zoom: ZoomSettings?) {
        guard zoom != self.zoom else { return }
        self.zoom = zoom
        applyShape()
        restart()
    }

    private func restart() {
        guard zoom != nil else {
            stop()
            hideAll()
            return
        }
        lastLocation = nil
        wake()
    }

    private func applyShape() {
        guard let zoom else { return }
        for target in targets {
            target.lensView.apply(effect: zoom.lensEffect, cornerRadius: zoom.lensCornerRadius)
        }
    }

    private func hideAll() {
        for target in targets {
            target.lensView.isHidden = true
        }
    }

    private func wake() {
        removeMonitors()
        stillFrames = 0
        tick()
    }

    private func sleep() {
        stopDisplayLink()
        guard zoom != nil, monitors.isEmpty else { return }
        monitors = NSEvent.addMonitors(matching: Self.movementEvents) { [weak self] _ in
            self?.wake()
        }
    }

    private func stop() {
        stopDisplayLink()
        removeMonitors()
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
        linkedScreenIndex = nil
    }

    private func removeMonitors() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
    }

    private func link(to index: Int) {
        guard linkedScreenIndex != index else { return }
        displayLink?.invalidate()
        let link = targets[index].screen.displayLink(target: self, selector: #selector(tick))
        link.add(to: .main, forMode: .common)
        displayLink = link
        linkedScreenIndex = index
    }

    @objc private func tick() {
        guard let zoom else { return }
        let location = NSEvent.mouseLocation
        guard location != lastLocation else {
            stillFrames += 1
            if stillFrames >= Self.stillFramesBeforeSleep { sleep() }
            return
        }
        stillFrames = 0
        lastLocation = location
        guard
            let index = DisplayCoordinates.indexOfScreen(
                containing: location, frames: targets.map(\.screen.frame))
        else {
            hideAll()
            sleep()
            return
        }
        link(to: index)
        let target = targets[index]
        let screenFrame = target.screen.frame
        let center = DisplayCoordinates.localPoint(location, in: screenFrame)
        let size = CGFloat(zoom.lensSize)
        let source = LensGeometry.sourceRect(
            center: center, lensSize: zoom.lensSize, screenSize: screenFrame.size, level: zoom.level)
        CATransaction.withoutActions {
            for (otherIndex, other) in targets.enumerated() where otherIndex != index {
                other.lensView.isHidden = true
            }
            target.lensView.frame = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
            target.lensView.setContentsRect(ZoomGeometry.unitRect(source, in: screenFrame.size))
            target.lensView.isHidden = false
        }
    }
}
