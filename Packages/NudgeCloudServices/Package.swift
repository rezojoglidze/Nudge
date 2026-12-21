// swift-tools-version: 6.0
import PackageDescription

/// The only package that talks to third-party services, so the rest of Nudge and its tests build
/// without them.
let package = Package(
    name: "NudgeCloudServices",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "NudgeCloudServices", targets: ["NudgeCloudServices"]),
    ],
    dependencies: [
        .package(path: "../NudgeCore"),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "13.3.0"),
    ],
    targets: [
        .target(
            name: "NudgeCloudServices",
            dependencies: [
                .product(name: "NudgeCore", package: "NudgeCore"),
                // The Core variant leaves out advertising-ID support and on-device ad conversion.
                .product(name: "FirebaseAnalyticsCore", package: "firebase-ios-sdk"),
                .product(name: "FirebaseRemoteConfig", package: "firebase-ios-sdk"),
            ]
        ),
    ]
)
