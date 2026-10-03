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
