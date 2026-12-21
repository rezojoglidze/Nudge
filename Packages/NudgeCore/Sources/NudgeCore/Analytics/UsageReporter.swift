import Foundation

/// Turns session milestones into the few usage events Nudge sends, only while `AnalyticsPolicy` and the
/// person's choice allow it and the remote switch is on. Otherwise nothing is recorded, not even locally.
///
/// It never ticks: the one timer is a single sleep until local midnight while a session runs, so a session
/// left on for days still counts each day it was active.
@MainActor
public final class UsageReporter {
    private static let snapshotInterval: TimeInterval = 7 * 24 * 60 * 60
    /// Wakes just after midnight, so the new day has begun even with a coarse clock.
    private static let rolloverMargin: TimeInterval = 1

    public private(set) var isEnabled = false
    /// The first decision always reaches the provider, even when it's "off".
    private var hasApplied = false

    private let analytics: any AnalyticsTracking
    private let policy: AnalyticsPolicy
    private let store: any UsageStateStoring
    private let clock: any SessionClock
    private let calendar: Calendar
    private let preferences: PreferencesController
    private let launchAtLogin: any LaunchAtLoginControlling
    private let context: @MainActor () -> [String: AnalyticsValue]
    private var state: UsageReportState
    private var isSessionActive = false
    private var dayRollover: Task<Void, Never>?

    /// - Parameter context: properties added to every event, such as the app language.
    public init(
        analytics: any AnalyticsTracking,
        policy: AnalyticsPolicy,
        store: any UsageStateStoring,
        clock: any SessionClock,
        preferences: PreferencesController,
        launchAtLogin: any LaunchAtLoginControlling,
        calendar: Calendar = .autoupdatingCurrent,
        context: @escaping @MainActor () -> [String: AnalyticsValue] = { [:] }
    ) {
        self.analytics = analytics
        self.policy = policy
        self.store = store
        self.clock = clock
        self.preferences = preferences
        self.launchAtLogin = launchAtLogin
        self.calendar = calendar
        self.context = context
        state = store.load()
    }

    /// Turning statistics off stops them at once and forgets the anonymous identity.
    public func apply(consent: AnalyticsConsent, remote: RemoteSettings) {
        let enabled = policy.allowsCollection(consent) && remote.isAnalyticsEnabled
        guard !hasApplied || enabled != isEnabled else { return }
        hasApplied = true
        isEnabled = enabled
        enabled ? begin() : end()
    }

    public func handle(_ event: SessionLifecycleEvent) {
        switch event {
        case .started(let configuration, let keepAwake):
            isSessionActive = true
            guard isEnabled else { return }
            send(.sessionStarted(configuration, keepAwake: keepAwake, at: clock.date, calendar: calendar))
            state.hasOpenSession = true
            recordActiveDay()
            sendSettingsSnapshotIfDue()
            scheduleDayRollover()
        case .ended(let summary, let reason):
            isSessionActive = false
            cancelDayRollover()
            guard isEnabled else { return }
            recordActiveDay()
            send(.sessionEnded(summary, reason: reason))
            state.hasOpenSession = false
        case .accessNeeded(let duringSession):
            let today = dayKey(for: clock.date)
            guard isEnabled, state.lastAccessNeededDay != today else { return }
            state.lastAccessNeededDay = today
            send(.accessNeeded(duringSession: duringSession))
        }
        commit()
    }

    public func onboardingCompleted(accessibilityGranted: Bool, finishedAllSteps: Bool) {
        guard isEnabled else { return }
        send(.onboardingCompleted(accessibilityGranted: accessibilityGranted, finishedAllSteps: finishedAllSteps))
        commit()
    }

    // MARK: - Private

    private func begin() {
        analytics.start()
        if state.hasOpenSession {
            send(.sessionInterrupted)
            state.hasOpenSession = false
        }
        sendSettingsSnapshotIfDue()
        if isSessionActive {
            recordActiveDay()
            scheduleDayRollover()
        }
        commit()
    }

    /// Turning statistics off forgets everything, so turning them on again starts fresh.
    private func end() {
        cancelDayRollover()
        analytics.stop()
        state = .initial
        store.save(state)
    }

    private func send(_ event: AnalyticsEvent) {
        analytics.track(event.adding(context()))
    }

    private func commit() {
        guard isEnabled else { return }
        store.save(state)
    }

    private func recordActiveDay() {
        let today = dayKey(for: clock.date)
        guard isEnabled, state.lastActiveDay != today else { return }
        state.lastActiveDay = today
        send(.activeDay)
    }

    private func sendSettingsSnapshotIfDue() {
        let now = clock.date
        if let last = state.lastSettingsSnapshot, now.timeIntervalSince(last) < Self.snapshotInterval { return }
        state.lastSettingsSnapshot = now
        send(.settingsSnapshot(preferences.preferences, launchesAtLogin: launchAtLogin.status != .disabled))
    }

    private func scheduleDayRollover() {
        cancelDayRollover()
        let clock = clock
        let calendar = calendar
        dayRollover = Task { [weak self] in
            while !Task.isCancelled {
                let date = clock.date
                guard let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) else { return }
                let wait = max(0, midnight.timeIntervalSince(date)) + Self.rolloverMargin
                do {
                    try await clock.sleep(until: clock.now + Duration(timeInterval: wait))
                } catch {
                    return
                }
                guard let self, !Task.isCancelled else { return }
                recordActiveDay()
                commit()
            }
        }
    }

    private func cancelDayRollover() {
        dayRollover?.cancel()
        dayRollover = nil
    }

    private func dayKey(for date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}
