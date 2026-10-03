public struct ZoomSettings: Codable, Equatable, Sendable {
    public static let levelRange: ClosedRange<Double> = 1.5...4

    public var level: Double = 2 {
        didSet { level = level.clamped(to: Self.levelRange) }
    }

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = ZoomSettings()
        decoded.level = container.value(.level, default: decoded.level)
        self = decoded
    }
}
