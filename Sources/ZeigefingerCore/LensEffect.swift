public enum LensEffect: String, Codable, CaseIterable, Sendable {
    case loupe
    case magnifyingGlass
    case fisheye

    public var bulge: Double {
        switch self {
        case .loupe: 0
        case .magnifyingGlass: 0.35
        case .fisheye: 0.9
        }
    }
}
