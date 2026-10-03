import CoreGraphics

public struct ZoomFollower: Sendable {
    private var focusByDisplay: [Int: CGPoint] = [:]

    public init() {}

    public mutating func step(
        goal: CGPoint,
        display: Int,
        screenSize: CGSize,
        level: Double
    ) -> (contentsRect: CGRect, isSettling: Bool) {
        let focus = focusByDisplay[display].map { ZoomGeometry.smoothed(from: $0, toward: goal) } ?? goal
        focusByDisplay[display] = focus
        let source = ZoomGeometry.sourceRect(focus: focus, screenSize: screenSize, level: level)
        return (ZoomGeometry.unitRect(source, in: screenSize), focus != goal)
    }

    public mutating func reset() {
        focusByDisplay.removeAll()
    }
}
