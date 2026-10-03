import CoreGraphics

public struct SpotlightGeometry: Equatable, Sendable {
    public let extent: Double
    public let clearUntil: Double
    public let fullDimFrom: Double

    public init(settings: SpotlightSettings, coveringScreens screenFrames: [CGRect]) {
        let union = screenFrames.reduce(CGRect.null) { $0.union($1) }
        let diagonal = union.isNull ? 0 : Double(hypot(union.width, union.height))
        let outerRadius = settings.radius + settings.softness
        extent = diagonal + outerRadius
        clearUntil = settings.radius / extent
        fullDimFrom = outerRadius / extent
    }

    public var layerSize: CGSize {
        CGSize(width: extent * 2, height: extent * 2)
    }
}
