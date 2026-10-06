// swift-tools-version: 6.2
import PackageDescription

let strictSettings: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
]

let package = Package(
    name: "Zeigefinger",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Zeigefinger", targets: ["Zeigefinger"])
    ],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "3.1.0"),
        .package(url: "https://github.com/modelcontextprotocol/swift-sdk", exact: "0.12.1"),
    ],
    targets: [
        .target(name: "ZeigefingerCore", swiftSettings: strictSettings),
        .executableTarget(
            name: "Zeigefinger",
            dependencies: ["ZeigefingerCore", "KeyboardShortcuts", .product(name: "MCP", package: "swift-sdk")],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "ZeigefingerCoreTests",
            dependencies: ["ZeigefingerCore"],
            swiftSettings: strictSettings
        ),
    ]
)
