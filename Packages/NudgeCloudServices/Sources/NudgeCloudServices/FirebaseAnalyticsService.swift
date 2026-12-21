import FirebaseAnalytics
import NudgeCore

/// Sends usage events to Google Analytics for Firebase. Collection is off in the Info.plist and turns on
/// only through `start()`, with every advertising use denied, so nothing is collected before it's allowed.
@MainActor
public final class FirebaseAnalyticsService: AnalyticsTracking {
    private static let advertisingDenied: [ConsentType: ConsentStatus] = [
        .adStorage: .denied, .adUserData: .denied, .adPersonalization: .denied,
    ]

    private init() {}

    /// `nil` without the Firebase configuration.
    public static func fromMainBundle() -> FirebaseAnalyticsService? {
        FirebaseSetup.isAvailable ? FirebaseAnalyticsService() : nil
    }

    /// Debug builds never collect, even if a release build on the same Mac left collection on.
    public static func keepCollectionOff() {
        guard FirebaseSetup.isAvailable else { return }
        FirebaseSetup.configureIfNeeded()
        Analytics.setAnalyticsCollectionEnabled(false)
    }

    public func start() {
        FirebaseSetup.configureIfNeeded()
        Analytics.setConsent(Self.advertisingDenied.merging([.analyticsStorage: .granted]) { $1 })
        Analytics.setAnalyticsCollectionEnabled(true)
    }

    /// Also deletes the app instance ID and anything collected but not yet uploaded.
    public func stop() {
        FirebaseSetup.configureIfNeeded()
        Analytics.setAnalyticsCollectionEnabled(false)
        Analytics.setConsent(Self.advertisingDenied.merging([.analyticsStorage: .denied]) { $1 })
        Analytics.resetAnalyticsData()
    }

    public func track(_ event: AnalyticsEvent) {
        Analytics.logEvent(event.name, parameters: event.properties.mapValues(\.firebaseValue))
    }
}

private extension AnalyticsValue {
    /// Firebase takes strings and numbers; flags become 1 or 0.
    var firebaseValue: Any {
        switch self {
        case .string(let value): value
        case .int(let value): value
        case .bool(let value): value ? 1 : 0
        }
    }
}
