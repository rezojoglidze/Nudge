// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NudgeDesignSystem",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "NudgeDesignSystem", targets: ["NudgeDesignSystem"]),
    ],
    dependencies: [
        .package(path: "../NudgeCore"),
    ],
    targets: [
        .target(
            name: "NudgeDesignSystem",
            dependencies: [.product(name: "NudgeCore", package: "NudgeCore")],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "NudgeDesignSystemTests",
            dependencies: ["NudgeDesignSystem", .product(name: "NudgeCore", package: "NudgeCore")]
        ),
    ]
)
