import Testing
@testable import ZeigefingerCore

@Test func zoomDefaultsAndClamping() {
    var zoom = ZoomSettings()
    #expect(zoom.level == 2)
    #expect(!AppSettings().zoomEnabled)
    zoom.level = 10
    #expect(zoom.level == 4)
    zoom.level = 1
    #expect(zoom.level == 1.5)
}

@Test func zoomDecodeClampsLevel() {
    #expect(decodeSettings(#"{"zoom":{"level":40}}"#).zoom.level == 4)
    #expect(decodeSettings(#"{"zoom":{"level":0.5}}"#).zoom.level == 1.5)
}

@Test func fullScreenIsTheDefaultZoomMode() {
    let zoom = ZoomSettings()
    #expect(zoom.mode == .fullScreen)
    #expect(!zoom.usesLens)
    #expect(zoom.lensShape == .circle)
    #expect(zoom.lensSize == 240)
}

@Test func usesLensSwitchesBetweenLensAndFullScreen() {
    var zoom = ZoomSettings()
    zoom.usesLens = true
    #expect(zoom.mode == .lens)
    zoom.usesLens = false
    #expect(zoom.mode == .fullScreen)
}

@Test func lensSizeIsClamped() {
    var zoom = ZoomSettings()
    zoom.lensSize = 50
    #expect(zoom.lensSize == ZoomSettings.lensSizeRange.lowerBound)
    zoom.lensSize = 900
    #expect(zoom.lensSize == ZoomSettings.lensSizeRange.upperBound)
}

@Test func lensCornerRadiusFollowsShape() {
    var zoom = ZoomSettings()
    zoom.lensSize = 200
    #expect(zoom.lensCornerRadius == 100)
    zoom.lensShape = .roundedSquare
    #expect(zoom.lensCornerRadius == 44)
}

@Test func savedZoomWithoutLensFieldsKeepsLevel() {
    let zoom = decodeSettings(#"{"zoom":{"level":3}}"#).zoom
    #expect(zoom.level == 3)
    #expect(zoom.mode == .fullScreen)
    #expect(zoom.lensSize == 240)
}

@Test func lensSettingsRoundTripAndClampOnDecode() {
    let zoom = decodeSettings(#"{"zoom":{"mode":"lens","lensShape":"roundedSquare","lensSize":999}}"#).zoom
    #expect(zoom.mode == .lens)
    #expect(zoom.lensShape == .roundedSquare)
    #expect(zoom.lensSize == ZoomSettings.lensSizeRange.upperBound)
}

@Test func loupeIsTheDefaultLensEffect() {
    #expect(ZoomSettings().lensEffect == .loupe)
    #expect(decodeSettings(#"{"zoom":{"level":3}}"#).zoom.lensEffect == .loupe)
    #expect(decodeSettings(#"{"zoom":{"lensEffect":"fisheye"}}"#).zoom.lensEffect == .fisheye)
}

@Test func removedPlainEffectLoadsAsLoupe() {
    #expect(decodeSettings(#"{"zoom":{"lensEffect":"plain","level":3}}"#).zoom.lensEffect == .loupe)
    #expect(decodeSettings(#"{"zoom":{"lensEffect":"plain","level":3}}"#).zoom.level == 3)
}

@Test func removedMagnifyingGlassLoadsAsFisheye() {
    #expect(decodeSettings(#"{"zoom":{"lensEffect":"magnifyingGlass","level":3}}"#).zoom.lensEffect == .fisheye)
    #expect(decodeSettings(#"{"zoom":{"lensEffect":"magnifyingGlass","level":3}}"#).zoom.level == 3)
}

@Test func lensEffectsAreListedLoupeFirst() {
    #expect(LensEffect.allCases == [.loupe, .fisheye])
}
