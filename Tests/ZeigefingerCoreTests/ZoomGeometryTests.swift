import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let screen = CGSize(width: 1600, height: 1000)

@Test func sourceRectIsScreenDividedByLevel() {
    let rect = ZoomGeometry.sourceRect(focus: CGPoint(x: 800, y: 500), screenSize: screen, level: 2)
    #expect(rect == CGRect(x: 400, y: 250, width: 800, height: 500))
}

@Test func pointUnderCursorStaysFixed() {
    let focus = CGPoint(x: 300, y: 700)
    for level in [1.5, 2, 3, 4] {
        let rect = ZoomGeometry.sourceRect(focus: focus, screenSize: screen, level: level)
        let fx = (focus.x - rect.minX) / rect.width
        let fy = (focus.y - rect.minY) / rect.height
        #expect(abs(fx - focus.x / screen.width) < 1e-9)
        #expect(abs(fy - focus.y / screen.height) < 1e-9)
    }
}

@Test func sourceRectIsClampedToScreenEdges() {
    for focus in [CGPoint(x: 0, y: 0), CGPoint(x: 1600, y: 1000), CGPoint(x: -500, y: 3000), CGPoint(x: 1599, y: 1)] {
        let rect = ZoomGeometry.sourceRect(focus: focus, screenSize: screen, level: 4)
        #expect(rect.minX >= 0 && rect.minY >= 0)
        #expect(rect.maxX <= screen.width && rect.maxY <= screen.height)
    }
}

@Test func unitRectNormalizesToScreen() {
    let unit = ZoomGeometry.unitRect(CGRect(x: 400, y: 250, width: 800, height: 500), in: screen)
    #expect(unit == CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5))
}

@Test func smoothingApproachesAndSettlesOnTarget() {
    var point = CGPoint(x: 0, y: 0)
    let target = CGPoint(x: 100, y: 40)
    point = ZoomGeometry.smoothed(from: point, toward: target)
    #expect(point == CGPoint(x: 25, y: 10))
    for _ in 0..<40 { point = ZoomGeometry.smoothed(from: point, toward: target) }
    #expect(point == target)
}

@Test func levelBelowOneShowsWholeScreen() {
    #expect(
        ZoomGeometry.sourceRect(focus: CGPoint(x: 300, y: 200), screenSize: screen, level: 0.5)
            == CGRect(origin: .zero, size: screen))
}

@Test func unitRectOfZeroSizedScreenIsFullUnit() {
    #expect(
        ZoomGeometry.unitRect(CGRect(x: 1, y: 2, width: 3, height: 4), in: .zero)
            == CGRect(x: 0, y: 0, width: 1, height: 1))
}

@Test func smoothingFactorAboveOneJumpsToTarget() {
    let target = CGPoint(x: 100, y: 40)
    #expect(ZoomGeometry.smoothed(from: .zero, toward: target, factor: 5) == target)
}
