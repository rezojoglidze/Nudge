// swift-tools-version: 6.0
import PackageDescription

/// Development tool: renders Nudge's screens in every state, in light and dark mode, for design review.
/// Usage: xcrun swift run --package-path Tools/SnapshotRenderer SnapshotRenderer <output-directory>
let package = Package(
    name: "SnapshotRenderer",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(path: "../../Packages/NudgeCore"),
        .package(path: "../../Packages/NudgeDesignSystem"),
        .package(path: "../../Packages/MenuBarFeature"),
        .package(path: "../../Packages/SettingsFeature"),
        .package(path: "../../Packages/OnboardingFeature"),
    ],
    targets: [
        .executableTarget(
            name: "SnapshotRenderer",
            dependencies: [
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeTestSupport", package: "NudgeCore"),
                .product(name: "NudgeDesignSystem", package: "NudgeDesignSystem"),
                .product(name: "MenuBarFeature", package: "MenuBarFeature"),
                .product(name: "SettingsFeature", package: "SettingsFeature"),
                .product(name: "OnboardingFeature", package: "OnboardingFeature"),
            ]
        ),
    ]
)
