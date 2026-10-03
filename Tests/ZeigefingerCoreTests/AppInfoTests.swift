import Testing
@testable import ZeigefingerCore

@Test func bundleIdentifierMatchesInfoPlist() {
    #expect(AppInfo.bundleIdentifier == "com.r16t.zeigefinger")
}
