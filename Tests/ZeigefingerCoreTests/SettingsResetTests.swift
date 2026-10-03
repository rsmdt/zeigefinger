import Foundation
import Testing
@testable import ZeigefingerCore

@Test(arguments: SettingsGroup.allCases)
func groupResetRestoresOnlyItsOwnFields(group: SettingsGroup) {
    let defaults = AppSettings()
    var expected = customizedSettings()
    switch group {
    case .highlightAppearance:
        expected.highlight = defaults.highlight
    case .rippleAppearance:
        expected.ripple = defaults.ripple
    case .spotlightAppearance:
        expected.spotlight = defaults.spotlight
    case .zoomMagnification:
        expected.zoom = defaults.zoom
    case .webcamCamera:
        expected.webcam.cameraID = defaults.webcam.cameraID
        expected.webcam.isMirrored = defaults.webcam.isMirrored
    case .webcamBubble:
        expected.webcam.shape = defaults.webcam.shape
        expected.webcam.size = defaults.webcam.size
    case .hiding:
        expected.hiding = defaults.hiding
    }
    var settings = customizedSettings()
    group.reset(&settings)
    #expect(settings == expected)
}

@Test func customizedSettingsDifferFromDefaultsInEveryGroup() {
    let settings = customizedSettings()
    let defaults = AppSettings()
    #expect(settings.highlight != defaults.highlight)
    #expect(settings.ripple != defaults.ripple)
    #expect(settings.spotlight != defaults.spotlight)
    #expect(settings.webcam != defaults.webcam)
    #expect(settings.zoom != defaults.zoom)
    #expect(settings.hiding != defaults.hiding)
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

@Test func rippleSizeIsClamped() {
    var ripple = RippleSettings()
    ripple.size = 1000
    #expect(ripple.size == RippleSettings.sizeRange.upperBound)
}

@Test func webcamSizeIsClampedAndDrivesCornerRadius() {
    var webcam = WebcamSettings()
    webcam.size = 10
    #expect(webcam.size == WebcamSettings.sizeRange.lowerBound)
    webcam.size = 300
    #expect(webcam.cornerRadius == 150)
}

@Test func legacyBubbleSizesStillLoad() {
    let json =
        #"{"webcamEnabled":true,"webcam":{"shape":"roundedRectangle","size":"large","isMirrored":false,"placement":{"relativeX":0,"relativeY":1}},"highlight":{"shape":"ring","color":{"red":1,"green":0,"blue":0,"alpha":1},"size":80,"opacity":0.5}}"#
    let settings = AppSettings.decoded(from: Data(json.utf8))
    #expect(settings.webcamEnabled)
    #expect(settings.webcam.size == 280)
    #expect(settings.webcam.shape == .roundedRectangle)
    #expect(!settings.webcam.isMirrored)
    #expect(settings.highlight.size == 80)
}

@Test func oneBrokenGroupDoesNotWipeTheOthers() {
    let json = #"{"highlightEnabled":false,"zoom":{"level":"oops"}}"#
    let settings = AppSettings.decoded(from: Data(json.utf8))
    #expect(!settings.highlightEnabled)
    #expect(settings.zoom == ZoomSettings())
}
