import NudgeCore

/// A fully wired engine backed by mocks and a manual clock.
@MainActor
public final class TestEnvironment {
    public let clock = ManualClock()
    public let cursor = MockCursor()
    public let activity: MockActivityMonitor
    public let permissions = MockPermissions()
    public let sleepPreventer = MockSleepPreventer()
    public let power: MockPowerMonitor
    public let systemEvents = MockSystemEvents()
    public let notifier = MockNotifier()
    public let store: InMemoryPreferencesStore
    public let preferences: PreferencesController
    public let engine: SessionEngine

    public init(preferences initial: NudgePreferences = .default, power status: PowerStatus = .externalPower) {
        activity = MockActivityMonitor(clock: clock)
        power = MockPowerMonitor(status: status)
        store = InMemoryPreferencesStore(initial)
        preferences = PreferencesController(store: store)
        engine = SessionEngine(
            preferences: preferences,
            dependencies: SessionEngine.Dependencies(
                clock: clock,
                cursor: cursor,
                activityMonitor: activity,
                permissions: permissions,
                sleepPreventer: sleepPreventer,
                powerMonitor: power,
                systemEvents: systemEvents,
                notifier: notifier
            )
        )
        preferences.onChange = { [weak engine] old, new in
            engine?.preferencesDidChange(from: old, to: new)
        }
        engine.startMonitoring()
    }

    public func updateConfiguration(_ change: (inout SessionConfiguration) -> Void) {
        preferences.update { change(&$0.configuration) }
    }

    /// Lets queued main-actor work (scheduler wake-ups, notifications) run to completion.
    public func settle() async {
        for _ in 0..<50 {
            await Task.yield()
        }
    }
}
