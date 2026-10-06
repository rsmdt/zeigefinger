import AppKit
import QuartzCore
import ZeigefingerCore

final class AssistantPointerLayer: CALayer {
    private static let color = NSColor.systemOrange
    private static let arrowScale: CGFloat = 1.4
    private static let arrowOutline: [CGPoint] = [
        CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 24), CGPoint(x: 6, y: 18), CGPoint(x: 10, y: 27),
        CGPoint(x: 14, y: 25), CGPoint(x: 10, y: 16), CGPoint(x: 18, y: 16),
    ]
    private static let arrowPadding: CGFloat = 3
    private static let emphasisInset: CGFloat = -6
    private static let emphasisCornerRadius: CGFloat = 8
    private static let spotlightDim: CGFloat = 0.45
    private static var labelFont: NSFont { NSFont.systemFont(ofSize: 14, weight: .semibold) }
    private static let labelPadding = CGSize(width: 10, height: 6)
    private static let fadeDuration: CFTimeInterval = 0.2
    private static let pulseDuration: CFTimeInterval = 0.9

    private enum Part: String {
        case emphasis
        case arrow
        case label
        case labelText
    }

    func place(in rect: CGRect) {
        frame = rect
        sublayers?.forEach { $0.removeFromSuperlayer() }
        let emphasis = CAShapeLayer()
        emphasis.name = Part.emphasis.rawValue
        emphasis.frame = bounds
        emphasis.fillRule = .evenOdd
        emphasis.lineWidth = 3
        emphasis.opacity = 0
        addSublayer(emphasis)
        let label = CALayer()
        label.name = Part.label.rawValue
        label.backgroundColor = Self.color.cgColor
        label.cornerRadius = 7
        label.opacity = 0
        let text = CATextLayer()
        text.name = Part.labelText.rawValue
        text.font = Self.labelFont
        text.fontSize = Self.labelFont.pointSize
        text.foregroundColor = NSColor.white.cgColor
        text.alignmentMode = .center
        label.addSublayer(text)
        addSublayer(label)
        let arrow = CAShapeLayer()
        arrow.name = Part.arrow.rawValue
        arrow.path = Self.arrowPath
        arrow.bounds = Self.arrowPath.boundingBoxOfPath.insetBy(dx: -Self.arrowPadding, dy: -Self.arrowPadding)
        arrow.anchorPoint = Self.arrowTipAnchor(in: arrow.bounds)
        arrow.fillColor = Self.color.cgColor
        arrow.strokeColor = NSColor.white.cgColor
        arrow.lineWidth = 2
        arrow.lineJoin = .round
        arrow.opacity = 0
        addSublayer(arrow)
    }

    override func layoutSublayers() {
        super.layoutSublayers()
        part(.emphasis)?.frame = bounds
    }

    func show(_ pointer: AssistantPointer?, display: CGRect) {
        guard let pointer, let arrow = part(.arrow), let label = part(.label),
            let emphasis = part(.emphasis) as? CAShapeLayer
        else {
            sublayers?.forEach { fade($0, to: 0) }
            return
        }
        let tip = DisplayCoordinates.layerPoint(pointer.tip, inDisplay: display)
        let wasVisible = arrow.opacity > 0
        let start = arrow.presentation()?.position ?? arrow.position
        CATransaction.withoutActions { arrow.position = tip }
        if wasVisible {
            let travel = CABasicAnimation(keyPath: "position")
            travel.fromValue = start
            travel.toValue = tip
            travel.duration = PointerTravel.duration(from: start, to: tip)
            travel.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            arrow.add(travel, forKey: "travel")
        }
        fade(arrow, to: 1)
        showLabel(pointer, label: label, display: display)
        showEmphasis(pointer, layer: emphasis, display: display)
    }

    private func showLabel(_ pointer: AssistantPointer, label: CALayer, display: CGRect) {
        guard let text = pointer.label, !text.isEmpty,
            let textLayer = label.sublayers?.first(where: { $0.name == Part.labelText.rawValue }) as? CATextLayer
        else {
            fade(label, to: 0)
            return
        }
        let textSize = (text as NSString).size(withAttributes: [.font: Self.labelFont])
        let size = CGSize(
            width: ceil(textSize.width) + 2 * Self.labelPadding.width,
            height: ceil(textSize.height) + 2 * Self.labelPadding.height)
        let frame = PointerLabel.frame(size: size, tip: pointer.tip, display: display)
        CATransaction.withoutActions {
            label.frame = DisplayCoordinates.layerRect(frame, inDisplay: display)
            textLayer.string = text
            textLayer.frame = label.bounds.insetBy(dx: Self.labelPadding.width, dy: Self.labelPadding.height)
            textLayer.contentsScale = contentsScale
        }
        fade(label, to: 1)
    }

    private func showEmphasis(_ pointer: AssistantPointer, layer: CAShapeLayer, display: CGRect) {
        let target = DisplayCoordinates.layerRect(pointer.target, inDisplay: display)
            .insetBy(dx: Self.emphasisInset, dy: Self.emphasisInset)
        let ring = CGPath(
            roundedRect: target, cornerWidth: Self.emphasisCornerRadius, cornerHeight: Self.emphasisCornerRadius,
            transform: nil)
        layer.removeAnimation(forKey: "pulse")
        switch pointer.emphasis {
        case .none:
            fade(layer, to: 0)
            return
        case .highlight:
            CATransaction.withoutActions {
                layer.path = ring
                layer.fillColor = nil
                layer.strokeColor = Self.color.cgColor
            }
            let pulse = CABasicAnimation(keyPath: "lineWidth")
            pulse.fromValue = 3
            pulse.toValue = 6
            pulse.duration = Self.pulseDuration
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            layer.add(pulse, forKey: "pulse")
        case .spotlight:
            let dim = CGMutablePath()
            dim.addRect(bounds)
            dim.addPath(ring)
            CATransaction.withoutActions {
                layer.path = dim
                layer.fillColor = NSColor.black.withAlphaComponent(Self.spotlightDim).cgColor
                layer.strokeColor = nil
            }
        }
        fade(layer, to: 1)
    }

    private func fade(_ layer: CALayer, to opacity: Float) {
        guard layer.opacity != opacity else { return }
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = layer.presentation()?.opacity ?? layer.opacity
        fade.toValue = opacity
        fade.duration = Self.fadeDuration
        layer.opacity = opacity
        layer.add(fade, forKey: "fade")
    }

    private func part(_ part: Part) -> CALayer? {
        sublayers?.first { $0.name == part.rawValue }
    }

    private static var arrowPath: CGPath {
        let height = (arrowOutline.map(\.y).max() ?? 0) * arrowScale
        let path = CGMutablePath()
        path.addLines(between: arrowOutline.map { CGPoint(x: $0.x * arrowScale, y: height - $0.y * arrowScale) })
        path.closeSubpath()
        return path
    }

    private static func arrowTipAnchor(in bounds: CGRect) -> CGPoint {
        let tip = CGPoint(x: 0, y: (arrowOutline.map(\.y).max() ?? 0) * arrowScale)
        return CGPoint(x: (tip.x - bounds.minX) / bounds.width, y: (tip.y - bounds.minY) / bounds.height)
    }
}
