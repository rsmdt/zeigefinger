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
        let defaults = HighlightSettings()
        let storedShape = (try? container.decodeIfPresent(String.self, forKey: .shape)) ?? ""
        let storedFill = try? container.decodeIfPresent(Bool.self, forKey: .isFilled)
        if let storedFill, let shape = HighlightShape(rawValue: storedShape) {
            self.shape = shape
            isFilled = storedFill
        } else if let legacy = Self.legacyShapes[storedShape] {
            shape = legacy.shape
            isFilled = legacy.isFilled
        } else {
            shape = defaults.shape
            isFilled = storedFill ?? defaults.isFilled
        }
        color = (try? container.decodeIfPresent(RGBAColor.self, forKey: .color)) ?? defaults.color
        size = ((try? container.decodeIfPresent(Double.self, forKey: .size)) ?? defaults.size).clamped(to: Self.sizeRange)
        opacity = ((try? container.decodeIfPresent(Double.self, forKey: .opacity)) ?? defaults.opacity).clamped(to: Self.opacityRange)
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
