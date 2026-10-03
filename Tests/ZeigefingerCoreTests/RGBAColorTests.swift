import Testing
@testable import ZeigefingerCore

@Test func parsesHexWithAndWithoutHash() {
    #expect(RGBAColor(hex: "#FF0000") == RGBAColor(red: 1, green: 0, blue: 0))
    #expect(RGBAColor(hex: "0A84FF")?.hex == "#0A84FF")
}

@Test func rejectsMalformedHex() {
    #expect(RGBAColor(hex: "#FFF") == nil)
    #expect(RGBAColor(hex: "#GGGGGG") == nil)
}

@Test func hexClampsOutOfRangeChannels() {
    #expect(RGBAColor(red: 1.5, green: -1, blue: 0.5).hex == "#FF0080")
}

@Test func rejectsSignedHex() {
    #expect(RGBAColor(hex: "#+FFFFF") == nil)
    #expect(RGBAColor(hex: "-00000") == nil)
}

@Test func parsesLowercaseHex() {
    #expect(RGBAColor(hex: "#0a84ff")?.hex == "#0A84FF")
}
