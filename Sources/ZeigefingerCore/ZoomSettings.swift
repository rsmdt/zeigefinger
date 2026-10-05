public enum ZoomMode: String, Codable, CaseIterable, Sendable {
    case lens
    case fullScreen
}

public enum LensShape: String, Codable, CaseIterable, Sendable {
    case circle
    case roundedSquare
}

public struct ZoomSettings: Codable, Equatable, Sendable {
    public static let levelRange: ClosedRange<Double> = 1.5...4
    public static let lensSizeRange: ClosedRange<Double> = 120...480

    public var level: Double = 2 {
        didSet { level = level.clamped(to: Self.levelRange) }
    }
    public var mode: ZoomMode = .fullScreen
    public var lensShape: LensShape = .circle
    public var lensEffect: LensEffect = .loupe
    public var lensSize: Double = 240 {
        didSet { lensSize = lensSize.clamped(to: Self.lensSizeRange) }
    }

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = ZoomSettings()
        decoded.level = container.value(.level, default: decoded.level)
        decoded.mode = container.value(.mode, default: decoded.mode)
        decoded.lensShape = container.value(.lensShape, default: decoded.lensShape)
        decoded.lensEffect = container.value(.lensEffect, default: decoded.lensEffect)
        decoded.lensSize = container.value(.lensSize, default: decoded.lensSize)
        self = decoded
    }

    public var usesLens: Bool {
        get { mode == .lens }
        set { mode = newValue ? .lens : .fullScreen }
    }

    public var lensCornerRadius: Double {
        switch lensShape {
        case .circle: lensSize / 2
        case .roundedSquare: lensSize * 0.22
        }
    }
}
