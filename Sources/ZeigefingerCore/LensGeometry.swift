import CoreGraphics

public enum LensGeometry {
    public static func sourceRect(center: CGPoint, lensSize: Double, screenSize: CGSize, level: Double) -> CGRect {
        let side = CGFloat(lensSize / max(1, level))
        let width = min(side, screenSize.width)
        let height = min(side, screenSize.height)
        return CGRect(
            x: (center.x - width / 2).clamped(to: 0...(screenSize.width - width)),
            y: (center.y - height / 2).clamped(to: 0...(screenSize.height - height)),
            width: width,
            height: height
        )
    }
}
