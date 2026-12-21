// swift-tools-version: 6.2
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
        // No traits: session replay, crash reporting and surveys stay out of the binary.
        .package(url: "https://github.com/PostHog/posthog-ios.git", from: "4.6.2", traits: []),
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "13.3.0"),
    ],
    targets: [
        .target(
            name: "NudgeCloudServices",
            dependencies: [
                .product(name: "NudgeCore", package: "NudgeCore"),
                .product(name: "PostHog", package: "posthog-ios"),
                .product(name: "FirebaseRemoteConfig", package: "firebase-ios-sdk"),
            ]
        ),
    ]
)
