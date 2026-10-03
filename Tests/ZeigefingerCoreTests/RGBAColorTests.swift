import Testing
@testable import ZeigefingerCore

@Test func rgbLiteralSplitsIntoChannels() {
    #expect(RGBAColor(rgb: 0xFF0000) == RGBAColor(red: 1, green: 0, blue: 0))
    #expect(RGBAColor(rgb: 0x0A84FF).hex == "#0A84FF")
    #expect(RGBAColor(rgb: 0x000000).alpha == 1)
}

@Test func hexClampsOutOfRangeChannels() {
    #expect(RGBAColor(red: 1.5, green: -1, blue: 0.5).hex == "#FF0080")
}
