public enum HighlightShape: String, Codable, CaseIterable, Sendable {
    case circle
    case square
}

public struct HighlightSettings: Codable, Equatable, Sendable {
    public static let sizeRange: ClosedRange<Double> = 16...200
    public static let opacityRange: ClosedRange<Double> = 0.1...1
    private static let legacyShapes: [String: (shape: HighlightShape, isFilled: Bool)] = [
        "ring": (.circle, false),
        "circle": (.circle, true),
        "squircle": (.square, true),
        "square": (.square, false),
    ]

    public var shape: HighlightShape = .circle
    public var isFilled = false
    public var color = RGBAColor(hex: "#FFD60A")!
    public var size: Double = 56 {
        didSet { size = size.clamped(to: Self.sizeRange) }
    }
    public var opacity: Double = 0.6 {
        didSet { opacity = opacity.clamped(to: Self.opacityRange) }
    }

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = HighlightSettings()
        let storedShape = container.value(.shape, default: "")
        let storedFill = try? container.decodeIfPresent(Bool.self, forKey: .isFilled)
        if let storedFill, let shape = HighlightShape(rawValue: storedShape) {
            decoded.shape = shape
            decoded.isFilled = storedFill
        } else if let legacy = Self.legacyShapes[storedShape] {
            decoded.shape = legacy.shape
            decoded.isFilled = legacy.isFilled
        } else {
            decoded.isFilled = storedFill ?? decoded.isFilled
        }
        decoded.color = container.value(.color, default: decoded.color)
        decoded.size = container.value(.size, default: decoded.size)
        decoded.opacity = container.value(.opacity, default: decoded.opacity)
        self = decoded
    }

    public var cornerRadius: Double {
        switch shape {
        case .circle: size / 2
        case .square: size * 0.3
        }
    }

    public var outlineWidth: Double {
        isFilled ? 0 : max(2, size / 10)
    }
}
