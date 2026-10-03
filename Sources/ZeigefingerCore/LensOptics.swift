public enum LensEffect: String, Codable, CaseIterable, Sendable {
    case plain
    case magnifyingGlass
    case fisheye
    case loupe
}

public enum LensRim: Sendable {
    case glass
    case metal
    case dark
    case barrel
}

public struct LensOptics: Equatable, Sendable {
    public let bulge: Double
    public let vignette: Double
    public let highlight: Double
    public let chromaticFringe: Double
    public let rim: LensRim
    public let rimWidth: Double
    public let castsShadow: Bool
}

extension LensEffect {
    public var optics: LensOptics {
        switch self {
        case .plain:
            LensOptics(
                bulge: 0, vignette: 0, highlight: 0, chromaticFringe: 0, rim: .glass, rimWidth: 6, castsShadow: false)
        case .magnifyingGlass:
            LensOptics(
                bulge: 0.35, vignette: 0.25, highlight: 0.45, chromaticFringe: 0, rim: .metal, rimWidth: 12,
                castsShadow: true)
        case .fisheye:
            LensOptics(
                bulge: 0.9, vignette: 0.5, highlight: 0.35, chromaticFringe: 0, rim: .dark, rimWidth: 10,
                castsShadow: true)
        case .loupe:
            LensOptics(
                bulge: 0, vignette: 0.15, highlight: 0.2, chromaticFringe: 0.012, rim: .barrel, rimWidth: 18,
                castsShadow: true)
        }
    }
}
