public struct RippleSettings: Codable, Equatable, Sendable {
    public var leftColor = RGBAColor(hex: "#0A84FF")!
    public var rightColor = RGBAColor(hex: "#FF453A")!
    public var size: Double = 64
    public var duration: Double = 0.45

    public init() {}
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
