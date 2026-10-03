import Foundation
import Testing
@testable import ZeigefingerCore

@Test func webcamDefaults() {
    let settings = AppSettings()
    #expect(!settings.webcamEnabled)
    #expect(settings.webcam.isMirrored)
    #expect(settings.webcam.shape == .circle)
    #expect(settings.webcam.cornerRadius == 100)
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

@Test func decodedWebcamSizeIsClamped() {
    #expect(decodeSettings(#"{"webcam":{"size":5000}}"#).webcam.size == WebcamSettings.sizeRange.upperBound)
}

@Test func unknownLegacyBubbleSizeFallsBackToDefault() {
    #expect(decodeSettings(#"{"webcam":{"size":"huge"}}"#).webcam.size == WebcamSettings().size)
}
