import Testing
@testable import ZeigefingerCore

@Test func spotlightDefaultsMatchAgreedValues() {
    let spotlight = SpotlightSettings()
    #expect(spotlight.radius == 160)
    #expect(spotlight.dim == 0.6)
    #expect(spotlight.softness == 48)
    #expect(!AppSettings().spotlightEnabled)
}

@Test func clampsSpotlightSettings() {
    var spotlight = SpotlightSettings()
    spotlight.radius = 0
    spotlight.dim = 2
    spotlight.softness = -5
    #expect(spotlight.radius == SpotlightSettings.radiusRange.lowerBound)
    #expect(spotlight.dim == SpotlightSettings.dimRange.upperBound)
    #expect(spotlight.softness == 0)
}

@Test func spotlightDecodeClampsOutOfRangeValues() {
    let spotlight = decodeSettings(#"{"spotlight":{"radius":5000,"dim":2,"softness":-4}}"#).spotlight
    #expect(spotlight.radius == SpotlightSettings.radiusRange.upperBound)
    #expect(spotlight.dim == SpotlightSettings.dimRange.upperBound)
    #expect(spotlight.softness == SpotlightSettings.softnessRange.lowerBound)
}

@Test func spotlightWithMissingFieldKeepsTheOthers() {
    let spotlight = decodeSettings(#"{"spotlight":{"radius":300}}"#).spotlight
    #expect(spotlight.radius == 300)
    #expect(spotlight.dim == SpotlightSettings().dim)
}
