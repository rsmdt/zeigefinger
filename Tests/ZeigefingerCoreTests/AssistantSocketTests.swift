import Testing
@testable import ZeigefingerCore

@Test func socketLivesInAFolderNamedAfterTheBundle() {
    let path = AssistantSocket.path(temporaryDirectory: "/var/folders/ab/xyz/T/", bundleID: "com.r16t.zeigefinger")
    #expect(path == "/var/folders/ab/xyz/T/com.r16t.zeigefinger/mcp.sock")
}

@Test func socketPathToleratesAMissingTrailingSlash() {
    let path = AssistantSocket.path(temporaryDirectory: "/tmp/T", bundleID: "com.r16t.Zeigefinger-setapp")
    #expect(path == "/tmp/T/com.r16t.Zeigefinger-setapp/mcp.sock")
}

@Test func socketPathTooLongForUnixSocketsIsRejected() {
    let longDirectory = "/" + String(repeating: "d", count: 100)
    #expect(AssistantSocket.path(temporaryDirectory: longDirectory, bundleID: "com.r16t.zeigefinger") == nil)
}
