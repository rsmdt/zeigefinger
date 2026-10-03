import CoreGraphics
import Testing
@testable import ZeigefingerCore

@Test func gradientStopsSitAtRadiusAndOuterEdge() {
    var spotlight = SpotlightSettings()
    spotlight.radius = 100
    spotlight.softness = 50
    let geometry = SpotlightGeometry(
        settings: spotlight, coveringScreens: [CGRect(x: 0, y: 0, width: 300, height: 400)])
    #expect(geometry.extent == 650)
    #expect(abs(geometry.clearUntil * geometry.extent - 100) < 1e-9)
    #expect(abs(geometry.fullDimFrom * geometry.extent - 150) < 1e-9)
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

@Test func spotlightWithNoScreensCoversOnlyOuterRadius() {
    var spotlight = SpotlightSettings()
    spotlight.radius = 100
    spotlight.softness = 50
    let geometry = SpotlightGeometry(settings: spotlight, coveringScreens: [])
    #expect(geometry.extent == 150)
    #expect(geometry.fullDimFrom == 1)
}
