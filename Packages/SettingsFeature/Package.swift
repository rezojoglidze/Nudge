// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SettingsFeature",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "SettingsFeature", targets: ["SettingsFeature"]),
    ],
    dependencies: [
        .package(path: "../NudgeCore"),
        .package(path: "../NudgeDesignSystem"),
    ],
    targets: [
        .target(
            name: "SettingsFeature",
            dependencies: [
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeDesignSystem", package: "NudgeDesignSystem"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SettingsFeatureTests",
            dependencies: [
                "SettingsFeature",
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeTestSupport", package: "NudgeCore"),
            ]
        ),
    ]
)
