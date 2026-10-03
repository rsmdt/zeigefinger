import CoreGraphics

public struct ZoomSettings: Codable, Equatable, Sendable {
    public static let levelRange: ClosedRange<Double> = 1.5...4

    public var level: Double = 2 {
        didSet { level = level.clamped(to: Self.levelRange) }
    }

    public init() {}

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        var decoded = ZoomSettings()
        decoded.level = container.value(.level, default: decoded.level)
        self = decoded
    }
}

public enum ZoomGeometry {
    public static let followFactor: Double = 0.25

    public static func sourceRect(focus: CGPoint, screenSize: CGSize, level: Double) -> CGRect {
        let scale = CGFloat(max(1, level))
        let width = screenSize.width / scale
        let height = screenSize.height / scale
        let focusX = focus.x.clamped(to: 0...screenSize.width)
        let focusY = focus.y.clamped(to: 0...screenSize.height)
        return CGRect(x: focusX - focusX / scale, y: focusY - focusY / scale, width: width, height: height)
    }

    public static func unitRect(_ rect: CGRect, in screenSize: CGSize) -> CGRect {
        guard screenSize.width > 0, screenSize.height > 0 else { return CGRect(x: 0, y: 0, width: 1, height: 1) }
        return CGRect(
            x: rect.minX / screenSize.width,
            y: rect.minY / screenSize.height,
            width: rect.width / screenSize.width,
            height: rect.height / screenSize.height
        )
    }

    public static func smoothed(from current: CGPoint, toward target: CGPoint, factor: Double = followFactor) -> CGPoint
    {
        let step = CGFloat(factor.clamped(to: 0...1))
        let next = CGPoint(x: current.x + (target.x - current.x) * step, y: current.y + (target.y - current.y) * step)
        if abs(next.x - target.x) < 0.25, abs(next.y - target.y) < 0.25 {
            return target
        }
        return next
    }
}
