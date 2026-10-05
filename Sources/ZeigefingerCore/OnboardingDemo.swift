import Foundation

public struct DemoPoint: Equatable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    func interpolated(to other: DemoPoint, by fraction: Double) -> DemoPoint {
        DemoPoint(x: x + (other.x - x) * fraction, y: y + (other.y - y) * fraction)
    }
}

public struct DemoRipple: Equatable, Sendable {
    public var position: DemoPoint
    public var progress: Double
    public var isRightClick: Bool
}

public struct DemoWebcamFrame: Equatable, Sendable {
    public var bubble: DemoPoint
    public var pointer: DemoPoint
}

public enum OnboardingDemo {
    public static let period = 6.0
    public static let rippleDuration = 0.12
    public static let clickPhases = [0.1, 0.35, 0.6, 0.85]

    static let restingPointer = DemoPoint(x: 0.5, y: 0.35)
    static let rightCorner = DemoPoint(x: 0.82, y: 0.74)
    static let leftCorner = DemoPoint(x: 0.18, y: 0.74)
    static let rightDrop = DemoPoint(x: 0.68, y: 0.66)
    static let leftDrop = DemoPoint(x: 0.32, y: 0.66)

    public static func phase(at time: Double) -> Double {
        let phase = (time / period).truncatingRemainder(dividingBy: 1)
        return phase < 0 ? phase + 1 : phase
    }

    public static func pointer(atPhase phase: Double) -> DemoPoint {
        let angle = 2 * Double.pi * phase
        return DemoPoint(x: 0.5 + 0.3 * sin(angle), y: 0.5 + 0.22 * sin(2 * angle))
    }

    public static func ripples(atPhase phase: Double) -> [DemoRipple] {
        clickPhases.enumerated().compactMap { index, clickPhase in
            let elapsed = (phase - clickPhase + 1).truncatingRemainder(dividingBy: 1)
            guard elapsed < rippleDuration else { return nil }
            return DemoRipple(
                position: pointer(atPhase: clickPhase),
                progress: elapsed / rippleDuration,
                isRightClick: index.isMultiple(of: 2) == false
            )
        }
    }

    public static func webcam(atPhase phase: Double) -> DemoWebcamFrame {
        if phase < 0.5 {
            return dragFrame(progress: phase * 2, from: rightCorner, dropAt: leftDrop, snapTo: leftCorner)
        }
        return dragFrame(progress: phase * 2 - 1, from: leftCorner, dropAt: rightDrop, snapTo: rightCorner)
    }

    private static func dragFrame(
        progress: Double, from start: DemoPoint, dropAt drop: DemoPoint, snapTo end: DemoPoint
    )
        -> DemoWebcamFrame
    {
        switch progress {
        case ..<0.3:
            let fraction = eased(progress / 0.3)
            return DemoWebcamFrame(bubble: start, pointer: restingPointer.interpolated(to: start, by: fraction))
        case ..<0.75:
            let position = start.interpolated(to: drop, by: eased((progress - 0.3) / 0.45))
            return DemoWebcamFrame(bubble: position, pointer: position)
        default:
            let fraction = eased((progress - 0.75) / 0.25)
            return DemoWebcamFrame(
                bubble: drop.interpolated(to: end, by: fraction),
                pointer: drop.interpolated(to: restingPointer, by: fraction)
            )
        }
    }

    private static func eased(_ fraction: Double) -> Double {
        let clamped = fraction.clamped(to: 0...1)
        return clamped * clamped * (3 - 2 * clamped)
    }
}
