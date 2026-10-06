import Foundation
@testable import ZeigefingerCore

func customizedSettings() -> AppSettings {
    var settings = AppSettings()
    settings.highlightEnabled = true
    settings.highlight.shape = .square
    settings.highlight.isFilled = true
    settings.highlight.color = RGBAColor(red: 0.2, green: 0.4, blue: 0.6)
    settings.highlight.size = 120
    settings.highlight.opacity = 0.35
    settings.rippleEnabled = true
    settings.ripple.leftColor = RGBAColor(red: 0, green: 1, blue: 0)
    settings.ripple.rightColor = RGBAColor(red: 1, green: 0, blue: 1)
    settings.ripple.size = 150
    settings.spotlightEnabled = true
    settings.spotlight.radius = 300
    settings.spotlight.dim = 0.3
    settings.spotlight.softness = 90
    settings.webcamEnabled = true
    settings.webcam.shape = .roundedRectangle
    settings.webcam.size = 350
    settings.webcam.isMirrored = false
    settings.webcam.cameraID = "camera-1"
    settings.webcam.placement = BubblePlacement(displayID: 3, relativeX: 0.25, relativeY: 0.75)
    settings.zoomEnabled = true
    settings.zoom.level = 3.5
    settings.hiding.hidesWhenInactive = false
    settings.hiding.delay = 8
    settings.assistantEnabled = true
    settings.hiding.hidesWhenTyping = false
    return settings
}

func decodeSettings(_ json: String) -> AppSettings {
    AppSettings.decoded(from: Data(json.utf8))
}
