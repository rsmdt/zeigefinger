public enum BubbleShape: String, Codable, CaseIterable, Sendable {
    case circle
    case roundedRectangle
}

public enum BubbleSize: String, Codable, CaseIterable, Sendable {
    case small
    case medium
    case large

    public var points: Double {
        switch self {
        case .small: 140
        case .medium: 200
        case .large: 280
        }
    }
}

public struct WebcamSettings: Codable, Equatable, Sendable {
    public var shape: BubbleShape = .circle
    public var size: BubbleSize = .medium
    public var isMirrored = true
    public var cameraID: String?
    public var placement = BubblePlacement.defaultPlacement

    public init() {}

    public var cornerRadius: Double {
        switch shape {
        case .circle: size.points / 2
        case .roundedRectangle: size.points * 0.22
        }
    }
}
