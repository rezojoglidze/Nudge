// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NudgeCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "NudgeCore", targets: ["NudgeCore"]),
        .library(name: "NudgeTestSupport", targets: ["NudgeTestSupport"]),
    ],
    targets: [
        .target(name: "NudgeCore"),
        .target(name: "NudgeTestSupport", dependencies: ["NudgeCore"]),
        .testTarget(name: "NudgeCoreTests", dependencies: ["NudgeCore", "NudgeTestSupport"]),
    ]
)
