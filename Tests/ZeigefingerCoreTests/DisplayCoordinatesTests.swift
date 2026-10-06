import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let primary = CGRect(x: 0, y: 0, width: 1512, height: 982)
private let externalAbove = CGRect(x: -200, y: 982, width: 2560, height: 1440)
private let externalLeft = CGRect(x: -1920, y: -300, width: 1920, height: 1080)

@Test func localPointIsRelativeToScreenOrigin() {
    let local = DisplayCoordinates.localPoint(CGPoint(x: -1000, y: 0), in: externalLeft)
    #expect(local == CGPoint(x: 920, y: 300))
}

@Test func picksScreenContainingPoint() {
    let frames = [primary, externalAbove, externalLeft]
    #expect(DisplayCoordinates.indexOfScreen(containing: CGPoint(x: 10, y: 10), frames: frames) == 0)
    #expect(DisplayCoordinates.indexOfScreen(containing: CGPoint(x: 10, y: 1500), frames: frames) == 1)
    #expect(DisplayCoordinates.indexOfScreen(containing: CGPoint(x: -10, y: 10), frames: frames) == 2)
    #expect(DisplayCoordinates.indexOfScreen(containing: CGPoint(x: 5000, y: 5000), frames: frames) == nil)
}

@Test func topEdgeOfTopmostScreenStillCounts() {
    let frames = [primary, externalAbove]
    #expect(DisplayCoordinates.indexOfScreen(containing: CGPoint(x: 500, y: externalAbove.maxY), frames: frames) == 1)
}

@Test func topLeftFrameOfThePrimaryDisplayStartsAtTheOrigin() {
    let primary = CGRect(x: 0, y: 0, width: 1512, height: 982)
    #expect(DisplayCoordinates.topLeftFrame(primary, primaryHeight: 982) == primary)
}

@Test func topLeftFrameFlipsDisplaysAboveAndBelowThePrimary() {
    let above = CGRect(x: 200, y: 982, width: 1920, height: 1080)
    let below = CGRect(x: -500, y: -900, width: 1600, height: 900)
    #expect(
        DisplayCoordinates.topLeftFrame(above, primaryHeight: 982)
            == CGRect(x: 200, y: -1080, width: 1920, height: 1080))
    #expect(
        DisplayCoordinates.topLeftFrame(below, primaryHeight: 982) == CGRect(x: -500, y: 982, width: 1600, height: 900))
}

@Test func appKitPointsFlipToTopLeft() {
    #expect(DisplayCoordinates.topLeftPoint(CGPoint(x: 100, y: 900), primaryHeight: 982) == CGPoint(x: 100, y: 82))
    #expect(DisplayCoordinates.topLeftPoint(CGPoint(x: 300, y: 1500), primaryHeight: 982) == CGPoint(x: 300, y: -518))
}

@Test func topLeftPointsMapIntoADisplaysLayer() {
    let primary = CGRect(x: 0, y: 0, width: 1512, height: 982)
    let above = CGRect(x: 200, y: -1080, width: 1920, height: 1080)
    #expect(DisplayCoordinates.layerPoint(CGPoint(x: 10, y: 20), inDisplay: primary) == CGPoint(x: 10, y: 962))
    #expect(DisplayCoordinates.layerPoint(CGPoint(x: 300, y: -1000), inDisplay: above) == CGPoint(x: 100, y: 1000))
}

@Test func layerRectsFlipWithinTheirDisplay() {
    let above = CGRect(x: 200, y: -1080, width: 1920, height: 1080)
    let rect = CGRect(x: 300, y: -1000, width: 100, height: 40)
    #expect(
        DisplayCoordinates.layerRect(rect, inDisplay: above) == CGRect(x: 100, y: 1000 - 40, width: 100, height: 40))
}
