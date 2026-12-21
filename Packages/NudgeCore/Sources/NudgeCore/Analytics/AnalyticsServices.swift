import Foundation

/// Sends usage statistics. Implementations never block or throw: analytics must not affect a session.
/// Delivery is the provider's job: it batches and retries on its own schedule.
@MainActor
public protocol AnalyticsTracking: AnyObject {
    /// Starts collecting. Called only when the policy and the person's choice allow it.
    func start()
    /// Stops collecting and forgets the anonymous identity. Also called when collection was never allowed,
    /// so a provider that remembers an earlier choice can't keep collecting.
    func stop()
    func track(_ event: AnalyticsEvent)
}

/// Values Nudge can change without a release. Every field has a local default, used offline and until
/// the first fetch succeeds.
public struct RemoteSettings: Equatable, Sendable {
    /// Turns usage statistics off for everyone, whatever they agreed to, if something goes wrong.
    public var isAnalyticsEnabled: Bool

    public static let defaults = RemoteSettings(isAnalyticsEnabled: true)

    public init(isAnalyticsEnabled: Bool) {
        self.isAnalyticsEnabled = isAnalyticsEnabled
    }
}

@MainActor
public protocol RemoteSettingsProviding: AnyObject {
    /// The last activated values: fetched earlier, or the defaults.
    var current: RemoteSettings { get }
    /// Fetches newer values in the background and calls `onChange` when they're activated.
    func start(onChange: @escaping @MainActor (RemoteSettings) -> Void)
}

/// What usage reporting remembers between launches.
public struct UsageReportState: Codable, Equatable, Sendable {
    public var lastActiveDay: String?
    public var lastAccessNeededDay: String?
    public var lastSettingsSnapshot: Date?
    /// A session started and hasn't reported its end yet.
    public var hasOpenSession: Bool

    public static let initial = UsageReportState(
        lastActiveDay: nil, lastAccessNeededDay: nil, lastSettingsSnapshot: nil, hasOpenSession: false
    )

    public init(lastActiveDay: String?, lastAccessNeededDay: String?, lastSettingsSnapshot: Date?, hasOpenSession: Bool) {
        self.lastActiveDay = lastActiveDay
        self.lastAccessNeededDay = lastAccessNeededDay
        self.lastSettingsSnapshot = lastSettingsSnapshot
        self.hasOpenSession = hasOpenSession
    }
}

@MainActor
public protocol UsageStateStoring: AnyObject {
    func load() -> UsageReportState
    func save(_ state: UsageReportState)
}
