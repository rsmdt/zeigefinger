import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let main = BubbleDisplay(
    id: 1,
    frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
    visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 950)
)
private let left = BubbleDisplay(
    id: 2,
    frame: CGRect(x: -1920, y: -300, width: 1920, height: 1080),
    visibleFrame: CGRect(x: -1920, y: -300, width: 1920, height: 1055)
)
private let size = CGSize(width: 200, height: 200)

@Test func placementOnKnownDisplayUsesItsVisibleFrame() {
    let placement = BubblePlacement(displayID: 2, relativeX: 0, relativeY: 0)
    let frame = BubbleLayout.frame(for: placement, size: size, displays: [main, left])
    #expect(frame == CGRect(x: -1920 + 24, y: -300 + 24, width: 200, height: 200))
}

@Test func unknownDisplayIDPositionsOnMain() {
    let placement = BubblePlacement(displayID: 99, relativeX: 0.2, relativeY: 0.8)
    let frame = BubbleLayout.frame(for: placement, size: size, displays: [main, left])
    #expect(frame == CGRect(x: 24, y: 950 - 24 - 200, width: 200, height: 200))
}

@Test func noDisplaysGivesNoFrame() {
    #expect(BubbleLayout.frame(for: .defaultPlacement, size: size, displays: []) == nil)
}

@Test func dropOnLeftSecondaryDisplayUsesItsVisibleFrame() {
    let drop = BubbleLayout.drop(origin: CGPoint(x: -1900, y: -280), size: size, displays: [main, left])
    #expect(drop?.origin == CGPoint(x: -1920 + 24, y: -300 + 24))
    #expect(drop?.placement == BubblePlacement(displayID: 2, relativeX: 0, relativeY: 0))
}

@Test func dropStraddlingDisplaysPicksDisplayUnderCenter() {
    let drop = BubbleLayout.drop(origin: CGPoint(x: -60, y: 400), size: size, displays: [main, left])
    #expect(drop?.placement.displayID == 1)
    #expect(drop?.origin.x == 24)
}

@Test func dropOffAllDisplaysFallsBackToFirst() {
    let drop = BubbleLayout.drop(origin: CGPoint(x: 9000, y: 9000), size: size, displays: [main, left])
    #expect(drop?.placement.displayID == 1)
    #expect(drop?.origin == CGPoint(x: 1512 - 24 - 200, y: 950 - 24 - 200))
}

@Test func dropWithoutDisplaysGivesNothing() {
    #expect(BubbleLayout.drop(origin: .zero, size: size, displays: []) == nil)
}
