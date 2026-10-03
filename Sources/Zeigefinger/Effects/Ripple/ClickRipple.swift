import AppKit
import ZeigefingerCore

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
        group.duration = RippleSettings.duration
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)

        CATransaction.begin()
        CATransaction.setCompletionBlock { ripple.removeFromSuperlayer() }
        hostLayer.addSublayer(ripple)
        ripple.add(group, forKey: "ripple")
        CATransaction.commit()
    }
}
