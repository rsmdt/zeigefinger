import CoreGraphics
import Testing
@testable import ZeigefingerCore

private let display = CGRect(x: 0, y: 0, width: 1512, height: 982)

@Test func pointerTipsAtTheCenterOfItsTarget() {
    let pointer = AssistantPointer(target: CGRect(x: 100, y: 200, width: 80, height: 20))
    #expect(pointer.tip == CGPoint(x: 140, y: 210))
}

@Test func travelTakesLongerForLongerDistancesWithinBounds() {
    let short = PointerTravel.duration(from: CGPoint(x: 0, y: 0), to: CGPoint(x: 10, y: 0))
    let medium = PointerTravel.duration(from: CGPoint(x: 0, y: 0), to: CGPoint(x: 600, y: 0))
    let long = PointerTravel.duration(from: CGPoint(x: 0, y: 0), to: CGPoint(x: 5_000, y: 0))
    #expect(short == PointerTravel.durationRange.lowerBound)
    #expect(medium > short && medium < long)
    #expect(long == PointerTravel.durationRange.upperBound)
}

@Test func labelSitsBelowRightOfTheTip() {
    let frame = PointerLabel.frame(size: CGSize(width: 120, height: 28), tip: CGPoint(x: 300, y: 300), display: display)
    #expect(frame.minX > 300 && frame.minY > 300)
}

@Test func labelFlipsAtTheRightAndBottomEdges() {
    let size = CGSize(width: 200, height: 28)
    let frame = PointerLabel.frame(size: size, tip: CGPoint(x: 1450, y: 960), display: display)
    #expect(frame.maxX <= 1450 && frame.maxY <= 960)
    #expect(display.contains(frame))
}

@Test func labelWiderThanTheSpaceStaysOnTheDisplay() {
    let frame = PointerLabel.frame(
        size: CGSize(width: 1_400, height: 28), tip: CGPoint(x: 700, y: 400), display: display)
    #expect(display.contains(frame))
}
