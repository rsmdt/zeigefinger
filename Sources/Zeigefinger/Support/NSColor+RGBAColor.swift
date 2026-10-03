import AppKit
import ZeigefingerCore

extension NSColor {
    convenience init(_ color: RGBAColor) {
        self.init(srgbRed: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
    }

    var rgbaColor: RGBAColor {
        let srgb = usingColorSpace(.sRGB) ?? self
        return RGBAColor(
            red: srgb.redComponent, green: srgb.greenComponent, blue: srgb.blueComponent, alpha: srgb.alphaComponent)
    }
}
