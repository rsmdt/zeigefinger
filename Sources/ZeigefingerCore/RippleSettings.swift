public struct RippleSettings: Codable, Equatable, Sendable {
    public static let sizeRange: ClosedRange<Double> = 24...200

    public var leftColor = RGBAColor(hex: "#0A84FF")!
    public var rightColor = RGBAColor(hex: "#FF453A")!
    public var size: Double = 64 {
        didSet { size = size.clamped(to: Self.sizeRange) }
    }
    public var duration: Double = 0.45

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = RippleSettings()
        decoded.leftColor = container.value(.leftColor, default: decoded.leftColor)
        decoded.rightColor = container.value(.rightColor, default: decoded.rightColor)
        decoded.size = container.value(.size, default: decoded.size)
        decoded.duration = container.value(.duration, default: decoded.duration)
        self = decoded
    }
}

public enum MouseButton: Sendable {
    case left
    case right
}

extension RippleSettings {
    public func color(for button: MouseButton) -> RGBAColor {
        switch button {
        case .left: leftColor
        case .right: rightColor
        }
    }
}
