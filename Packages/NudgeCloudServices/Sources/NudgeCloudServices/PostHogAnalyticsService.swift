import Foundation
import NudgeCore
import PostHog

/// Properties the SDK adds on its own that Nudge doesn't need: the exact time zone, the Mac model, the
/// screen size, the network type and the full locale. Language, laptop or desktop, and country cover it.
private let droppedProperties: Set<String> = [
    "$timezone", "$locale", "$device_model", "$device_name",
    "$screen_width", "$screen_height", "$viewport_width", "$viewport_height",
    "$network_wifi", "$network_cellular",
]

/// Sends usage events to PostHog's EU cloud. The SDK is set up only after the person opts in, with every
/// automatic capture off, so the events `UsageReporter` builds are the only ones sent.
@MainActor
public final class PostHogAnalyticsService: AnalyticsTracking {
    private static let host = "https://eu.i.posthog.com"
    /// `UsageReporter` flushes after every event; the SDK's timer only retries what failed while offline.
    private static let retryInterval: TimeInterval = 15 * 60

    private let projectToken: String
    private var isSetUp = false
    private var sdk: PostHogSDK { PostHogSDK.shared }

    public init(projectToken: String) {
        self.projectToken = projectToken
    }

    /// The project token comes from `PostHog-Info.plist`, which isn't in the public repository.
    /// Builds without it have no analytics.
    public static func fromMainBundle() -> PostHogAnalyticsService? {
        guard let url = Bundle.main.url(forResource: "PostHog-Info", withExtension: "plist"),
              let info = NSDictionary(contentsOf: url),
              let token = info["ProjectToken"] as? String,
              !token.isEmpty
        else { return nil }
        return PostHogAnalyticsService(projectToken: token)
    }

    public func start() {
        if !isSetUp {
            sdk.setup(Self.configuration(projectToken: projectToken))
            isSetUp = true
        }
        // The SDK persists an opt-out across launches; consent in Nudge's preferences is what counts.
        sdk.optIn()
    }

    public func stop() {
        guard isSetUp else { return }
        sdk.optOut()
        sdk.reset()
    }

    public func track(_ event: AnalyticsEvent) {
        guard isSetUp else { return }
        sdk.capture(event.name, properties: event.properties.mapValues(\.posthogValue))
    }

    public func flush() {
        guard isSetUp else { return }
        sdk.flush()
    }

    private static func configuration(projectToken: String) -> PostHogConfig {
        let config = PostHogConfig(projectToken: projectToken, host: host)
        config.captureApplicationLifecycleEvents = false
        config.captureScreenViews = false
        config.enableSwizzling = false
        config.preloadFeatureFlags = false
        config.sendFeatureFlagEvent = false
        config.setDefaultPersonProperties = false
        config.personProfiles = .identifiedOnly
        config.flushIntervalSeconds = retryInterval
        config.setBeforeSend([{ event in
            event.properties = event.properties.filter { !droppedProperties.contains($0.key) }
            return event
        }])
        return config
    }
}

private extension AnalyticsValue {
    var posthogValue: Any {
        switch self {
        case .string(let value): value
        case .int(let value): value
        case .bool(let value): value
        }
    }
}
