import AppKit
import ZeigefingerCore

@MainActor
final class ClickMonitor {
    private static let clickEvents: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]

    private var monitors: [Any] = []

    init(onClick: @escaping @MainActor (CGPoint, MouseButton) -> Void) {
        let handle: @MainActor (NSEvent) -> Void = { event in
            onClick(NSEvent.mouseLocation, event.type == .rightMouseDown ? .right : .left)
        }
        if let global = NSEvent.addGlobalMonitorForEvents(matching: Self.clickEvents, handler: { event in
            MainActor.assumeIsolated { handle(event) }
        }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: Self.clickEvents, handler: { event in
            MainActor.assumeIsolated { handle(event) }
            return event
        }) {
            monitors.append(local)
        }
    }

    isolated deinit {
        monitors.forEach(NSEvent.removeMonitor)
    }
}

enum ClickRipple {
    static func play(in hostLayer: CALayer, at position: CGPoint, color: RGBAColor, settings: RippleSettings) {
        let ripple = CAShapeLayer()
        let size = settings.size
        ripple.bounds = CGRect(x: 0, y: 0, width: size, height: size)
        ripple.position = position
        ripple.path = CGPath(ellipseIn: ripple.bounds.insetBy(dx: 2, dy: 2), transform: nil)
        ripple.fillColor = NSColor(color).withAlphaComponent(0.25).cgColor
        ripple.strokeColor = NSColor(color).cgColor
        ripple.lineWidth = 3
        ripple.opacity = 0
        ripple.contentsScale = hostLayer.contentsScale

        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.2
        scale.toValue = 1
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = settings.duration
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)

        CATransaction.begin()
        CATransaction.setCompletionBlock { ripple.removeFromSuperlayer() }
        hostLayer.addSublayer(ripple)
        ripple.add(group, forKey: "ripple")
        CATransaction.commit()
    }
}
