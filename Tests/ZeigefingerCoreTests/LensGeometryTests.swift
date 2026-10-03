import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let screen = CGSize(width: 1600, height: 1000)

@Test func lensShowsTheAreaAroundThePointerMagnified() {
    let rect = LensGeometry.sourceRect(center: CGPoint(x: 800, y: 500), lensSize: 240, screenSize: screen, level: 2)
    #expect(rect == CGRect(x: 740, y: 440, width: 120, height: 120))
}

@Test func lensSourceStaysInsideTheScreenAtEdges() {
    let corner = LensGeometry.sourceRect(center: CGPoint(x: 5, y: 995), lensSize: 240, screenSize: screen, level: 2)
    #expect(corner == CGRect(x: 0, y: 880, width: 120, height: 120))
    let outside = LensGeometry.sourceRect(center: CGPoint(x: 9000, y: -50), lensSize: 240, screenSize: screen, level: 4)
    #expect(outside == CGRect(x: 1540, y: 0, width: 60, height: 60))
}

@Test func lensLevelBelowOneShowsUnmagnifiedArea() {
    let rect = LensGeometry.sourceRect(center: CGPoint(x: 800, y: 500), lensSize: 240, screenSize: screen, level: 0.5)
    #expect(rect.size == CGSize(width: 240, height: 240))
}

@Test func lensLargerThanScreenIsLimitedToTheScreen() {
    let tiny = CGSize(width: 100, height: 80)
    let rect = LensGeometry.sourceRect(center: CGPoint(x: 50, y: 40), lensSize: 480, screenSize: tiny, level: 1.5)
    #expect(rect == CGRect(x: 0, y: 0, width: 100, height: 80))
}
