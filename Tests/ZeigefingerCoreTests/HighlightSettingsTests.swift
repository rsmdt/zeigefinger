import Foundation
import Testing
@testable import ZeigefingerCore

@Test func highlightDefaultsMatchAgreedValues() {
    let highlight = HighlightSettings()
    #expect(highlight.shape == .circle)
    #expect(!highlight.isFilled)
    #expect(highlight.color.hex == "#FFD60A")
    #expect(highlight.size == 56)
    #expect(highlight.opacity == 0.6)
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

@Test func shapesAreCircleThenSquare() {
    #expect(HighlightShape.allCases == [.circle, .square])
}

@Test(arguments: [
    ("ring", HighlightShape.circle, false),
    ("circle", .circle, true),
    ("squircle", .square, true),
    ("square", .square, false),
])
func legacyHighlightShapesKeepTheirLook(stored: String, shape: HighlightShape, isFilled: Bool) {
    let json =
        #"{"highlight":{"shape":"\#(stored)","size":90,"opacity":0.4,"color":{"red":1,"green":0,"blue":0,"alpha":1}}}"#
    let highlight = AppSettings.decoded(from: Data(json.utf8)).highlight
    #expect(highlight.shape == shape)
    #expect(highlight.isFilled == isFilled)
    #expect(highlight.size == 90)
    #expect(highlight.color.hex == "#FF0000")
}

@Test func unknownHighlightShapeKeepsStoredFill() {
    let highlight = decodeSettings(#"{"highlight":{"shape":"triangle","isFilled":true}}"#).highlight
    #expect(highlight.shape == .circle)
    #expect(highlight.isFilled)
}

@Test func decodedHighlightValuesAreClamped() {
    let highlight = decodeSettings(#"{"highlight":{"size":900,"opacity":0}}"#).highlight
    #expect(highlight.size == HighlightSettings.sizeRange.upperBound)
    #expect(highlight.opacity == HighlightSettings.opacityRange.lowerBound)
}
