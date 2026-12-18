// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OnboardingFeature",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "OnboardingFeature", targets: ["OnboardingFeature"]),
    ],
    dependencies: [
        .package(path: "../NudgeCore"),
        .package(path: "../NudgeDesignSystem"),
    ],
    targets: [
        .target(
            name: "OnboardingFeature",
            dependencies: [
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeDesignSystem", package: "NudgeDesignSystem"),
            ]
        ),
        .testTarget(
            name: "OnboardingFeatureTests",
            dependencies: [
                "OnboardingFeature",
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeTestSupport", package: "NudgeCore"),
            ]
        ),
    ]
)
