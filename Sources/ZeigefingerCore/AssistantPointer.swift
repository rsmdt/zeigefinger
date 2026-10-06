import CoreGraphics
import Foundation

public enum AssistantEmphasis: String, CaseIterable, Sendable {
    case highlight
    case spotlight
    case none
}

public struct AssistantPointer: Equatable, Sendable {
    public var target: CGRect
    public var label: String?
    public var emphasis: AssistantEmphasis

    public init(target: CGRect, label: String? = nil, emphasis: AssistantEmphasis = .highlight) {
        self.target = target
        self.label = label
        self.emphasis = emphasis
    }

    public var tip: CGPoint {
        CGPoint(x: target.midX, y: target.midY)
    }
}

public enum PointerTravel {
    public static let durationRange: ClosedRange<TimeInterval> = 0.25...0.8
    static let pointsPerSecond: Double = 1_800

    public static func duration(from start: CGPoint, to end: CGPoint) -> TimeInterval {
        let distance = hypot(end.x - start.x, end.y - start.y)
        return (distance / pointsPerSecond).clamped(to: durationRange)
    }
}

public enum PointerLabel {
    static let offset = CGSize(width: 22, height: 26)
    static let margin: CGFloat = 8

    public static func frame(size: CGSize, tip: CGPoint, display: CGRect) -> CGRect {
        var origin = CGPoint(x: tip.x + offset.width, y: tip.y + offset.height)
        if origin.x + size.width > display.maxX - margin {
            origin.x = tip.x - offset.width - size.width
        }
        if origin.y + size.height > display.maxY - margin {
            origin.y = tip.y - offset.height - size.height
        }
        origin.x = origin.x.clamped(
            to: display.minX + margin...max(display.minX + margin, display.maxX - margin - size.width))
        origin.y = origin.y.clamped(
            to: display.minY + margin...max(display.minY + margin, display.maxY - margin - size.height))
        return CGRect(
            origin: origin, size: CGSize(width: min(size.width, display.width - 2 * margin), height: size.height))
    }
}
