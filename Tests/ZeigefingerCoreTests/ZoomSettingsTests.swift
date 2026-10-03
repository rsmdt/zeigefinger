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
