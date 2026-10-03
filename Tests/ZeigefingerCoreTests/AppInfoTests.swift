import Foundation
import Testing
@testable import ZeigefingerCore

@Test func appNameMatchesInfoPlist() throws {
    let plistURL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../Resources/Info.plist")
    let plist = try #require(NSDictionary(contentsOf: plistURL) as? [String: Any])
    #expect(plist["CFBundleName"] as? String == AppInfo.name)
    #expect(plist["CFBundleExecutable"] as? String == AppInfo.name)
}
