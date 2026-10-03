import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let primary = CGRect(x: 0, y: 0, width: 1512, height: 982)
private let externalAbove = CGRect(x: -200, y: 982, width: 2560, height: 1440)
private let externalLeft = CGRect(x: -1920, y: -300, width: 1920, height: 1080)

@Test func flipsPointsBetweenAppKitAndQuartzOnPrimary() {
    let appKit = CGPoint(x: 100, y: 900)
    let quartz = DisplayCoordinates.quartzPoint(fromAppKit: appKit, primaryScreenHeight: primary.height)
    #expect(quartz == CGPoint(x: 100, y: 82))
    #expect(DisplayCoordinates.appKitPoint(fromQuartz: quartz, primaryScreenHeight: primary.height) == appKit)
}

@Test func convertsSecondaryDisplayFramesToQuartz() {
    let above = DisplayCoordinates.quartzRect(fromAppKit: externalAbove, primaryScreenHeight: primary.height)
    #expect(above == CGRect(x: -200, y: -1440, width: 2560, height: 1440))
    let left = DisplayCoordinates.quartzRect(fromAppKit: externalLeft, primaryScreenHeight: primary.height)
    #expect(left == CGRect(x: -1920, y: 202, width: 1920, height: 1080))
    #expect(DisplayCoordinates.appKitRect(fromQuartz: left, primaryScreenHeight: primary.height) == externalLeft)
}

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
