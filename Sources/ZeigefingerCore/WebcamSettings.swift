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
        let defaults = WebcamSettings()
        shape = (try? container.decodeIfPresent(BubbleShape.self, forKey: .shape)) ?? defaults.shape
        if let points = try? container.decodeIfPresent(Double.self, forKey: .size) {
            size = points.clamped(to: Self.sizeRange)
        } else {
            size = Self.legacySizes[(try? container.decodeIfPresent(String.self, forKey: .size)) ?? ""] ?? defaults.size
        }
        isMirrored = (try? container.decodeIfPresent(Bool.self, forKey: .isMirrored)) ?? defaults.isMirrored
        cameraID = try? container.decodeIfPresent(String.self, forKey: .cameraID)
        placement = (try? container.decodeIfPresent(BubblePlacement.self, forKey: .placement)) ?? defaults.placement
    }

    public var cornerRadius: Double {
        switch shape {
        case .circle: size / 2
        case .roundedRectangle: size * 0.22
        }
    }
}
