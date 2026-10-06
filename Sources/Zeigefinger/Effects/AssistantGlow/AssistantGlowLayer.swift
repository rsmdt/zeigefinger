import AppKit
import QuartzCore

final class AssistantGlowLayer: CALayer {
    private static let color = NSColor.systemOrange
    private static let borderWidth: CGFloat = 2
    private static let glowDepth: CGFloat = 44
    private static let glowAlpha: CGFloat = 0.55
    private static let dimmedGlowOpacity: Float = 0.55
    private static let fadeDuration: CFTimeInterval = 0.35
    private static let pulseDuration: CFTimeInterval = 1.4

    func place(in rect: CGRect) {
        frame = rect
        borderColor = Self.color.cgColor
        borderWidth = Self.borderWidth
        opacity = 0
        sublayers?.forEach { $0.removeFromSuperlayer() }
        let depth = Self.glowDepth
        let strips: [(frame: CGRect, from: CGPoint, to: CGPoint)] = [
            (
                CGRect(x: 0, y: rect.height - depth, width: rect.width, height: depth), CGPoint(x: 0.5, y: 1),
                CGPoint(x: 0.5, y: 0)
            ),
            (CGRect(x: 0, y: 0, width: rect.width, height: depth), CGPoint(x: 0.5, y: 0), CGPoint(x: 0.5, y: 1)),
            (CGRect(x: 0, y: 0, width: depth, height: rect.height), CGPoint(x: 0, y: 0.5), CGPoint(x: 1, y: 0.5)),
            (
                CGRect(x: rect.width - depth, y: 0, width: depth, height: rect.height), CGPoint(x: 1, y: 0.5),
                CGPoint(x: 0, y: 0.5)
            ),
        ]
        for strip in strips {
            let gradient = CAGradientLayer()
            gradient.frame = strip.frame
            gradient.colors = [
                Self.color.withAlphaComponent(Self.glowAlpha).cgColor, Self.color.withAlphaComponent(0).cgColor,
            ]
            gradient.startPoint = strip.from
            gradient.endPoint = strip.to
            addSublayer(gradient)
        }
    }

    func setVisible(_ isVisible: Bool) {
        let target: Float = isVisible ? 1 : 0
        guard opacity != target else { return }
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = presentation()?.opacity ?? opacity
        fade.toValue = target
        fade.duration = Self.fadeDuration
        opacity = target
        add(fade, forKey: "fade")
        for strip in sublayers ?? [] {
            guard isVisible else {
                strip.removeAnimation(forKey: "pulse")
                continue
            }
            let pulse = CABasicAnimation(keyPath: "opacity")
            pulse.fromValue = 1
            pulse.toValue = Self.dimmedGlowOpacity
            pulse.duration = Self.pulseDuration
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            strip.add(pulse, forKey: "pulse")
        }
    }
}
