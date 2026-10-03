import CoreGraphics

public struct SpotlightSettings: Codable, Equatable, Sendable {
    public static let radiusRange: ClosedRange<Double> = 40...600
    public static let dimRange: ClosedRange<Double> = 0.1...0.95
    public static let softnessRange: ClosedRange<Double> = 0...200

    public var radius: Double = 160 {
        didSet { radius = radius.clamped(to: Self.radiusRange) }
    }
    public var dim: Double = 0.6 {
        didSet { dim = dim.clamped(to: Self.dimRange) }
    }
    public var softness: Double = 48 {
        didSet { softness = softness.clamped(to: Self.softnessRange) }
    }

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = SpotlightSettings()
        decoded.radius = container.value(.radius, default: decoded.radius)
        decoded.dim = container.value(.dim, default: decoded.dim)
        decoded.softness = container.value(.softness, default: decoded.softness)
        self = decoded
    }
}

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
