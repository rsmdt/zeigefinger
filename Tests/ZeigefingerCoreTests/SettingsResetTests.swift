import Foundation
import Testing
@testable import ZeigefingerCore

private func customized() -> AppSettings {
    var settings = AppSettings()
    settings.highlightEnabled = false
    settings.highlight.shape = .square
    settings.highlight.size = 120
    settings.ripple.size = 150
    settings.ripple.leftColor = RGBAColor(hex: "#00FF00")!
    settings.spotlight.radius = 300
    settings.zoom.level = 3.5
    settings.webcam.cameraID = "camera-1"
    settings.webcam.isMirrored = false
    settings.webcam.shape = .roundedRectangle
    settings.webcam.size = 350
    settings.webcam.placement = BubblePlacement(displayID: 3, relativeX: 0, relativeY: 1)
    settings.hiding.hidesWhenInactive = false
    settings.hiding.delay = 8
    return settings
}

@Test func eachGroupResetsOnlyItsOwnValues() {
    for group in SettingsGroup.allCases {
        var settings = customized()
        group.reset(&settings)
        let untouched = customized()
        switch group {
        case .highlightAppearance:
            #expect(settings.highlight == HighlightSettings())
            #expect(settings.ripple == untouched.ripple)
        case .rippleAppearance:
            #expect(settings.ripple == RippleSettings())
            #expect(settings.highlight == untouched.highlight)
        case .spotlightAppearance:
            #expect(settings.spotlight == SpotlightSettings())
            #expect(settings.zoom == untouched.zoom)
        case .zoomMagnification:
            #expect(settings.zoom == ZoomSettings())
            #expect(settings.spotlight == untouched.spotlight)
        case .webcamCamera:
            #expect(settings.webcam.cameraID == nil)
            #expect(settings.webcam.isMirrored)
            #expect(settings.webcam.size == 350)
        case .webcamBubble:
            #expect(settings.webcam.shape == .circle)
            #expect(settings.webcam.size == 200)
            #expect(settings.webcam.cameraID == "camera-1")
        case .hiding:
            #expect(settings.hiding == HidingSettings())
            #expect(settings.zoom == untouched.zoom)
        }
        #expect(settings.highlightEnabled == false)
        #expect(settings.webcam.placement == untouched.webcam.placement)
    }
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
    let json = #"{"highlight":{"shape":"\#(stored)","size":90,"opacity":0.4,"color":{"red":1,"green":0,"blue":0,"alpha":1}}}"#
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
    let json = #"{"webcamEnabled":true,"webcam":{"shape":"roundedRectangle","size":"large","isMirrored":false,"placement":{"relativeX":0,"relativeY":1}},"highlight":{"shape":"ring","color":{"red":1,"green":0,"blue":0,"alpha":1},"size":80,"opacity":0.5}}"#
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
