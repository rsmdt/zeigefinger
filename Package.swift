// swift-tools-version: 6.2
import Foundation
import PackageDescription

let commandLineToolsTestingPlugins = "/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing"
let testingPluginFlags: [SwiftSetting] =
    FileManager.default.fileExists(atPath: commandLineToolsTestingPlugins)
    ? [.unsafeFlags(["-plugin-path", commandLineToolsTestingPlugins])]
    : []

let package = Package(
    name: "Zeigefinger",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Zeigefinger", targets: ["Zeigefinger"])
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "1.10.0")
    ],
    targets: [
        .target(name: "ZeigefingerCore"),
        .executableTarget(
            name: "Zeigefinger",
            dependencies: ["ZeigefingerCore", "KeyboardShortcuts"]
        ),
        .testTarget(
            name: "ZeigefingerCoreTests",
            dependencies: ["ZeigefingerCore"],
            swiftSettings: testingPluginFlags
        ),
    ]
)
