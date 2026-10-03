public enum BubbleShape: String, Codable, CaseIterable, Sendable {
    case circle
    case roundedRectangle
}

public struct WebcamSettings: Codable, Equatable, Sendable {
    public static let sizeRange: ClosedRange<Double> = 120...400
    private static let legacySizes: [String: Double] = ["small": 140, "medium": 200, "large": 280]

    public var shape: BubbleShape = .circle
    public var size: Double = 200 {
        didSet { size = size.clamped(to: Self.sizeRange) }
    }
    public var isMirrored = true
    public var cameraID: String?
    public var placement = BubblePlacement.defaultPlacement

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = WebcamSettings()
        decoded.shape = container.value(.shape, default: decoded.shape)
        if let points = try? container.decodeIfPresent(Double.self, forKey: .size) {
            decoded.size = points
        } else if let legacySize = Self.legacySizes[container.value(.size, default: "")] {
            decoded.size = legacySize
        }
        decoded.isMirrored = container.value(.isMirrored, default: decoded.isMirrored)
        decoded.cameraID = try? container.decodeIfPresent(String.self, forKey: .cameraID)
        decoded.placement = container.value(.placement, default: decoded.placement)
        self = decoded
    }

    public var cornerRadius: Double {
        switch shape {
        case .circle: size / 2
        case .roundedRectangle: size * 0.22
        }
    }
}
