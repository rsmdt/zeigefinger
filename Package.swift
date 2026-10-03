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
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", exact: "1.10.0")
    ],
    targets: [
        .target(name: "ZeigefingerCore", swiftSettings: strictSettings),
        .executableTarget(
            name: "Zeigefinger",
            dependencies: ["ZeigefingerCore", "KeyboardShortcuts"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "ZeigefingerCoreTests",
            dependencies: ["ZeigefingerCore"],
            swiftSettings: strictSettings
        ),
    ]
)
