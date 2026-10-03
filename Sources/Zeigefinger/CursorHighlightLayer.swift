import AppKit
import ZeigefingerCore

final class CursorHighlightLayer: CALayer {
    func apply(_ highlight: HighlightSettings) {
        let color = NSColor(highlight.color).cgColor
        bounds = CGRect(x: 0, y: 0, width: highlight.size, height: highlight.size)
        cornerRadius = highlight.cornerRadius
        cornerCurve = .continuous
        backgroundColor = highlight.isFilled ? color : nil
        borderColor = color
        borderWidth = highlight.outlineWidth
        opacity = Float(highlight.opacity)
    }
}

extension NSColor {
    convenience init(_ color: RGBAColor) {
        self.init(srgbRed: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
    }

    var rgbaColor: RGBAColor {
        let srgb = usingColorSpace(.sRGB) ?? self
        return RGBAColor(red: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent, alpha: srgb.alphaComponent)
    }
}
