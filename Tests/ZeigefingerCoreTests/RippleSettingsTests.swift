import Testing
@testable import ZeigefingerCore

@Test func rippleColorsPerButton() {
    let ripple = RippleSettings()
    #expect(ripple.color(for: .left).hex == "#0A84FF")
    #expect(ripple.color(for: .right).hex == "#FF453A")
    #expect(!AppSettings().rippleEnabled)
}

@Test func rippleSizeIsClamped() {
    var ripple = RippleSettings()
    ripple.size = 1000
    #expect(ripple.size == RippleSettings.sizeRange.upperBound)
}

@Test func rippleDecodeClampsOutOfRangeValues() {
    let ripple = decodeSettings(#"{"ripple":{"size":5000}}"#).ripple
    #expect(ripple.size == RippleSettings.sizeRange.upperBound)
}

@Test func rippleWithMissingFieldKeepsStoredColors() {
    let ripple = decodeSettings(#"{"ripple":{"leftColor":{"red":0,"green":1,"blue":0,"alpha":1},"size":100}}"#).ripple
    #expect(ripple.leftColor.hex == "#00FF00")
    #expect(ripple.size == 100)
    #expect(ripple.rightColor == RippleSettings().rightColor)
}
