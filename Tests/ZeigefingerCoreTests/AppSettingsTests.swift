import Foundation
import Testing
@testable import ZeigefingerCore

@Test func defaultsMatchAgreedValues() {
    let settings = AppSettings()
    #expect(settings.highlightEnabled)
    #expect(settings.highlight.shape == .ring)
    #expect(settings.highlight.color.hex == "#FFD60A")
    #expect(settings.highlight.size == 56)
    #expect(settings.highlight.opacity == 0.6)
}

@Test func roundTripsThroughJSON() {
    var settings = AppSettings()
    settings.highlightEnabled = false
    settings.highlight.shape = .squircle
    settings.highlight.size = 80
    #expect(AppSettings.decoded(from: settings.encoded()) == settings)
}

@Test func fallsBackToDefaultsForMissingOrCorruptData() {
    #expect(AppSettings.decoded(from: nil) == AppSettings())
    #expect(AppSettings.decoded(from: Data("garbage".utf8)) == AppSettings())
    #expect(AppSettings.decoded(from: Data("{}".utf8)) == AppSettings())
}

@Test func clampsHighlightSizeAndOpacity() {
    var highlight = HighlightSettings()
    highlight.size = 1000
    highlight.opacity = 0
    #expect(highlight.size == HighlightSettings.sizeRange.upperBound)
    #expect(highlight.opacity == HighlightSettings.opacityRange.lowerBound)
}

@Test func shapeGeometry() {
    var highlight = HighlightSettings()
    highlight.size = 60
    highlight.shape = .circle
    #expect(highlight.cornerRadius == 30)
    #expect(highlight.isFilled)
    highlight.shape = .ring
    #expect(highlight.ringWidth == 6)
    #expect(!highlight.isFilled)
    highlight.shape = .squircle
    #expect(highlight.cornerRadius == 18)
}
