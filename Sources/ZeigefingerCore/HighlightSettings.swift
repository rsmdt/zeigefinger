public enum HighlightShape: String, Codable, CaseIterable, Sendable {
    case circle
    case ring
    case squircle
}

public struct HighlightSettings: Codable, Equatable, Sendable {
    public static let sizeRange: ClosedRange<Double> = 16...200
    public static let opacityRange: ClosedRange<Double> = 0.1...1

    public var shape: HighlightShape = .ring
    public var color = RGBAColor(hex: "#FFD60A")!
    public var size: Double = 56 {
        didSet { size = size.clamped(to: Self.sizeRange) }
    }
    public var opacity: Double = 0.6 {
        didSet { opacity = opacity.clamped(to: Self.opacityRange) }
    }

    public init() {}

    public var cornerRadius: Double {
        switch shape {
        case .circle, .ring: size / 2
        case .squircle: size * 0.3
        }
    }

    public var ringWidth: Double {
        shape == .ring ? max(2, size / 10) : 0
    }

    public var isFilled: Bool {
        shape != .ring
    }
}
