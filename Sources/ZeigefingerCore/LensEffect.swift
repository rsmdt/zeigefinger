public enum LensEffect: String, Codable, CaseIterable, Sendable {
    case loupe
    case fisheye

    private static let removedMagnifyingGlass = "magnifyingGlass"

    public init(from decoder: any Decoder) throws {
        let rawValue = try decoder.singleValueContainer().decode(String.self)
        guard let effect = LensEffect(rawValue: rawValue == Self.removedMagnifyingGlass ? "fisheye" : rawValue)
        else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Unknown lens effect"))
        }
        self = effect
    }

    public var bulge: Double {
        switch self {
        case .loupe: 0
        case .fisheye: 0.35
        }
    }
}
