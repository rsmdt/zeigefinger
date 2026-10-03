import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let visible = CGRect(x: 0, y: 0, width: 1000, height: 800)
private let size = CGSize(width: 200, height: 200)

@Test func defaultPlacementIsBottomRight() {
    let origin = BubbleLayout.origin(for: .defaultPlacement, size: size, in: visible)
    #expect(origin == CGPoint(x: 1000 - 24 - 200, y: 24))
    #expect(BubblePlacement.defaultPlacement.nearestCorner == .bottomRight)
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

@Test func webcamDefaults() {
    let settings = AppSettings()
    #expect(!settings.webcamEnabled)
    #expect(settings.webcam.isMirrored)
    #expect(settings.webcam.shape == .circle)
    #expect(settings.webcam.cornerRadius == 100)
}
