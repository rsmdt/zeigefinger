import CoreGraphics
import Foundation
import Testing
@testable import ZeigefingerCore

private func decode(_ json: String) -> AppSettings {
    AppSettings.decoded(from: Data(json.utf8))
}

@Test func rippleDecodeClampsOutOfRangeValues() {
    let ripple = decode(#"{"ripple":{"size":5000}}"#).ripple
    #expect(ripple.size == RippleSettings.sizeRange.upperBound)
}

@Test func rippleWithMissingFieldKeepsStoredColors() {
    let ripple = decode(#"{"ripple":{"leftColor":{"red":0,"green":1,"blue":0,"alpha":1},"size":100}}"#).ripple
    #expect(ripple.leftColor.hex == "#00FF00")
    #expect(ripple.size == 100)
    #expect(ripple.rightColor == RippleSettings().rightColor)
}

@Test func spotlightDecodeClampsOutOfRangeValues() {
    let spotlight = decode(#"{"spotlight":{"radius":5000,"dim":2,"softness":-4}}"#).spotlight
    #expect(spotlight.radius == SpotlightSettings.radiusRange.upperBound)
    #expect(spotlight.dim == SpotlightSettings.dimRange.upperBound)
    #expect(spotlight.softness == SpotlightSettings.softnessRange.lowerBound)
}

@Test func spotlightWithMissingFieldKeepsTheOthers() {
    let spotlight = decode(#"{"spotlight":{"radius":300}}"#).spotlight
    #expect(spotlight.radius == 300)
    #expect(spotlight.dim == SpotlightSettings().dim)
}

@Test func zoomDecodeClampsLevel() {
    #expect(decode(#"{"zoom":{"level":40}}"#).zoom.level == 4)
    #expect(decode(#"{"zoom":{"level":0.5}}"#).zoom.level == 1.5)
}

@Test func decodedPlacementIsClampedToUnitSquare() {
    let placement = decode(#"{"webcam":{"placement":{"displayID":2,"relativeX":5,"relativeY":-3}}}"#).webcam.placement
    #expect(placement == BubblePlacement(displayID: 2, relativeX: 1, relativeY: 0))
    let visible = CGRect(x: 0, y: 0, width: 1000, height: 800)
    let size = CGSize(width: 200, height: 200)
    let origin = BubbleLayout.origin(for: placement, size: size, in: visible)
    #expect(visible.contains(CGRect(origin: origin, size: size)))
}

@Test func placementWithoutDisplayIDLoads() {
    let placement = decode(#"{"webcam":{"placement":{"relativeX":0,"relativeY":1}}}"#).webcam.placement
    #expect(placement == BubblePlacement(displayID: nil, relativeX: 0, relativeY: 1))
}
