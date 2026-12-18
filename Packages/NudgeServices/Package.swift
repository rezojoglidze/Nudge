// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NudgeServices",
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
            dependencies: [.product(name: "NudgeCore", package: "NudgeCore")]
        ),
        .testTarget(
            name: "NudgeServicesTests",
            dependencies: ["NudgeServices", .product(name: "NudgeCore", package: "NudgeCore")]
        ),
    ]
)
