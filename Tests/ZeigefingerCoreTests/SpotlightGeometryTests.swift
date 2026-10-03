import CoreGraphics
import Testing
@testable import ZeigefingerCore

@Test func spotlightDefaultsMatchAgreedValues() {
    let spotlight = SpotlightSettings()
    #expect(spotlight.radius == 160)
    #expect(spotlight.dim == 0.6)
    #expect(spotlight.softness == 48)
    #expect(!AppSettings().spotlightEnabled)
}

@Test func gradientStopsSitAtRadiusAndOuterEdge() {
    var spotlight = SpotlightSettings()
    spotlight.radius = 100
    spotlight.softness = 50
    let geometry = SpotlightGeometry(
        settings: spotlight, coveringScreens: [CGRect(x: 0, y: 0, width: 300, height: 400)])
    #expect(geometry.extent == 650)
    #expect(geometry.clearUntil * geometry.extent == 100)
    #expect(geometry.fullDimFrom * geometry.extent == 150)
    #expect(geometry.layerSize == CGSize(width: 1300, height: 1300))
}

@Test func extentCoversAllScreensFromAnyCursorPosition() {
    let screens = [CGRect(x: 0, y: 0, width: 1512, height: 982), CGRect(x: -1920, y: -300, width: 1920, height: 1080)]
    let geometry = SpotlightGeometry(settings: SpotlightSettings(), coveringScreens: screens)
    let union = screens[0].union(screens[1])
    let farthestCornerDistance = Double(hypot(union.width, union.height))
    #expect(geometry.extent >= farthestCornerDistance)
}

@Test func zeroSoftnessGivesHardEdge() {
    var spotlight = SpotlightSettings()
    spotlight.softness = 0
    let geometry = SpotlightGeometry(
        settings: spotlight, coveringScreens: [CGRect(x: 0, y: 0, width: 100, height: 100)])
    #expect(geometry.clearUntil == geometry.fullDimFrom)
}

@Test func clampsSpotlightSettings() {
    var spotlight = SpotlightSettings()
    spotlight.radius = 0
    spotlight.dim = 2
    spotlight.softness = -5
    #expect(spotlight.radius == SpotlightSettings.radiusRange.lowerBound)
    #expect(spotlight.dim == SpotlightSettings.dimRange.upperBound)
    #expect(spotlight.softness == 0)
}

@Test func rippleColorsPerButton() {
    let ripple = RippleSettings()
    #expect(ripple.color(for: .left).hex == "#0A84FF")
    #expect(ripple.color(for: .right).hex == "#FF453A")
    #expect(AppSettings().rippleEnabled)
}
