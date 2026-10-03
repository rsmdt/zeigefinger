import Foundation
import Testing
@testable import ZeigefingerCore

@Test func defaultsMatchAgreedValues() {
    let settings = AppSettings()
    #expect(settings.highlightEnabled)
    #expect(settings.highlight.shape == .circle)
    #expect(!settings.highlight.isFilled)
    #expect(settings.highlight.color.hex == "#FFD60A")
    #expect(settings.highlight.size == 56)
    #expect(settings.highlight.opacity == 0.6)
}

@Test func roundTripsThroughJSON() {
    var settings = AppSettings()
    settings.highlightEnabled = false
    settings.highlight.shape = .square
    settings.highlight.isFilled = true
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
    highlight.shape = .square
    #expect(highlight.cornerRadius == 18)
}

@Test func fillControlsOutline() {
    var highlight = HighlightSettings()
    highlight.size = 60
    highlight.isFilled = false
    #expect(highlight.outlineWidth == 6)
    highlight.isFilled = true
    #expect(highlight.outlineWidth == 0)
}
