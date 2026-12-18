// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MenuBarFeature",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "MenuBarFeature", targets: ["MenuBarFeature"]),
    ],
    dependencies: [
        .package(path: "../NudgeCore"),
        .package(path: "../NudgeDesignSystem"),
    ],
    targets: [
        .target(
            name: "MenuBarFeature",
            dependencies: [
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeDesignSystem", package: "NudgeDesignSystem"),
            ]
        ),
        .testTarget(
            name: "MenuBarFeatureTests",
            dependencies: [
                "MenuBarFeature",
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "NudgeTestSupport", package: "NudgeCore"),
            ]
        ),
    ]
)
