import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let visible = CGRect(x: 0, y: 0, width: 1000, height: 800)
private let size = CGSize(width: 200, height: 200)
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

@Test func defaultPlacementIsBottomRight() {
    let origin = BubbleLayout.origin(for: .defaultPlacement, size: size, in: visible)
    #expect(origin == CGPoint(x: 1000 - 24 - 200, y: 24))
}

@Test func snapsToNearbyEdges() {
    let nearTopLeft = BubbleLayout.snappedOrigin(CGPoint(x: 50, y: 540), size: size, in: visible)
    #expect(nearTopLeft == CGPoint(x: 24, y: 576))
}

@Test func keepsFreePositionAwayFromEdges() {
    let middle = BubbleLayout.snappedOrigin(CGPoint(x: 400, y: 300), size: size, in: visible)
    #expect(middle == CGPoint(x: 400, y: 300))
}

@Test func clampsOffscreenDragsBackInside() {
    let offscreen = BubbleLayout.snappedOrigin(CGPoint(x: 5000, y: -300), size: size, in: visible)
    #expect(offscreen == CGPoint(x: 776, y: 24))
}

@Test func placementRoundTripsThroughOrigin() {
    let origin = CGPoint(x: 300, y: 250)
    let placement = BubbleLayout.placement(forOrigin: origin, size: size, in: visible, displayID: 7)
    #expect(placement.displayID == 7)
    #expect(BubbleLayout.origin(for: placement, size: size, in: visible) == origin)
}

@Test func cornerStaysPutWhenBubbleSizeChanges() {
    let placement = BubblePlacement(displayID: 1, relativeX: 0, relativeY: 1)
    let small = BubbleLayout.origin(for: placement, size: CGSize(width: 140, height: 140), in: visible)
    let large = BubbleLayout.origin(for: placement, size: CGSize(width: 280, height: 280), in: visible)
    #expect(small.y + 140 == large.y + 280)
    #expect(small.x == large.x)
}

@Test func keepsPlacementWhenDisplayIsConnected() {
    let placement = BubblePlacement(displayID: 5, relativeX: 0.3, relativeY: 0.6)
    #expect(placement.resolved(availableDisplayIDs: [1, 5], mainDisplayID: 1) == placement)
}

@Test func movesToSameCornerOnMainDisplayWhenDisplayIsGone() {
    let placement = BubblePlacement(displayID: 5, relativeX: 0.2, relativeY: 0.9)
    let resolved = placement.resolved(availableDisplayIDs: [1], mainDisplayID: 1)
    #expect(resolved == BubblePlacement(displayID: 1, relativeX: 0, relativeY: 1))
}

@Test func firstLaunchStartsOnMainDisplay() {
    let resolved = BubblePlacement.defaultPlacement.resolved(availableDisplayIDs: [1, 2], mainDisplayID: 2)
    #expect(resolved == BubblePlacement(displayID: 2, relativeX: 1, relativeY: 0))
}

@Test func decodedPlacementIsClampedToUnitSquare() {
    let placement = decodeSettings(#"{"webcam":{"placement":{"displayID":2,"relativeX":5,"relativeY":-3}}}"#).webcam
        .placement
    #expect(placement == BubblePlacement(displayID: 2, relativeX: 1, relativeY: 0))
    let origin = BubbleLayout.origin(for: placement, size: size, in: visible)
    #expect(visible.contains(CGRect(origin: origin, size: size)))
}

@Test func placementWithoutDisplayIDLoads() {
    let placement = decodeSettings(#"{"webcam":{"placement":{"relativeX":0,"relativeY":1}}}"#).webcam.placement
    #expect(placement == BubblePlacement(displayID: nil, relativeX: 0, relativeY: 1))
}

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

@Test(arguments: [
    (0.2, 0.9, 0.0, 1.0),
    (0.8, 0.9, 1.0, 1.0),
    (0.2, 0.1, 0.0, 0.0),
    (0.8, 0.1, 1.0, 0.0),
])
func movesEachCornerToTheSameCornerOnMain(x: Double, y: Double, expectedX: Double, expectedY: Double) {
    let placement = BubblePlacement(displayID: 5, relativeX: x, relativeY: y)
    let resolved = placement.resolved(availableDisplayIDs: [1], mainDisplayID: 1)
    #expect(resolved == BubblePlacement(displayID: 1, relativeX: expectedX, relativeY: expectedY))
}

@Test func exactCenterResolvesToTopRight() {
    let placement = BubblePlacement(displayID: 5, relativeX: 0.5, relativeY: 0.5)
    #expect(
        placement.resolved(availableDisplayIDs: [1], mainDisplayID: 1)
            == BubblePlacement(displayID: 1, relativeX: 1, relativeY: 1))
}

@Test func initClampsRelativeCoordinates() {
    let placement = BubblePlacement(displayID: nil, relativeX: -2, relativeY: 7)
    #expect(placement.relativeX == 0)
    #expect(placement.relativeY == 1)
}

@Test func bubbleLargerThanVisibleAreaStaysAtMarginOrigin() {
    let small = CGRect(x: 0, y: 0, width: 300, height: 300)
    let big = CGSize(width: 400, height: 400)
    let margin = BubbleLayout.margin
    #expect(BubbleLayout.origin(for: .defaultPlacement, size: big, in: small) == CGPoint(x: margin, y: margin))
    #expect(BubbleLayout.snappedOrigin(CGPoint(x: 120, y: 80), size: big, in: small) == CGPoint(x: margin, y: margin))
    let placement = BubbleLayout.placement(forOrigin: CGPoint(x: margin, y: margin), size: big, in: small, displayID: 1)
    #expect(placement == BubblePlacement(displayID: 1, relativeX: 0, relativeY: 0))
}
