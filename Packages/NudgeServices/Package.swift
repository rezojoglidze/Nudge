// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NudgeServices",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "NudgeServices", targets: ["NudgeServices"]),
    ],
    dependencies: [
        .package(path: "../NudgeCore"),
    ],
    targets: [
        .target(
            name: "NudgeServices",
            dependencies: [.product(name: "NudgeCore", package: "NudgeCore")],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "NudgeServicesTests",
            dependencies: ["NudgeServices", .product(name: "NudgeCore", package: "NudgeCore")]
        ),
    ]
)
