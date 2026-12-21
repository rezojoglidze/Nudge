import Foundation
import Testing
@testable import NudgeCore
import NudgeTestSupport

@Suite("Usage reporting")
@MainActor
struct UsageReporterTests {
    @MainActor
    private struct Fixture {
        let clock = ManualClock()
        let analytics = MockAnalytics()
        let store: InMemoryUsageStateStore
        let preferences = PreferencesController(store: InMemoryPreferencesStore())
        let launchAtLogin = MockLaunchAtLogin()
        let reporter: UsageReporter

        init(state: UsageReportState = .initial, requiresExplicitConsent: Bool = true) {
            store = InMemoryUsageStateStore(state)
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            reporter = UsageReporter(
                analytics: analytics, policy: AnalyticsPolicy(requiresExplicitConsent: requiresExplicitConsent),
                store: store, clock: clock, preferences: preferences,
                launchAtLogin: launchAtLogin, calendar: calendar, context: { ["app_language": .string("en")] }
            )
        }

        func optIn() {
            reporter.apply(consent: .granted, remote: .defaults)
        }

        func startSession(_ configuration: SessionConfiguration = .default) {
            reporter.handle(.started(configuration, keepAwake: .default))
        }

        func endSession(_ reason: SessionEndReason = .stopped) {
            let summary = SessionSummary(mode: .both, startDate: clock.date, endDate: clock.date, activeDuration: .seconds(5_430), movementCount: 12)
            reporter.handle(.ended(summary, reason: reason))
        }

        func settle() async {
            for _ in 0..<50 { await Task.yield() }
        }
    }

    // MARK: Consent and the remote switch

    @Test func statisticsAreOnByDefaultWhereNoConsentIsNeeded() {
        let fixture = Fixture(requiresExplicitConsent: false)
        fixture.reporter.apply(consent: .undecided, remote: .defaults)
        fixture.startSession()

        #expect(fixture.reporter.isEnabled)
        #expect(fixture.analytics.eventNames.contains("session_started"))
    }

    @Test func turningStatisticsOffStopsThemAtOnce() {
        let fixture = Fixture(requiresExplicitConsent: false)
        fixture.reporter.apply(consent: .undecided, remote: .defaults)
        fixture.reporter.apply(consent: .denied, remote: .defaults)
        let sent = fixture.analytics.events.count
        fixture.startSession()

        #expect(fixture.analytics.stopCount == 1)
        #expect(fixture.analytics.events.count == sent)
    }

    @Test func nothingHappensBeforeConsentWhereItsNeeded() {
        let fixture = Fixture()
        fixture.reporter.apply(consent: .undecided, remote: .defaults)
        fixture.startSession()
        fixture.reporter.handle(.accessNeeded(duringSession: false))
        fixture.endSession()
        fixture.reporter.onboardingCompleted(accessibilityGranted: true, finishedAllSteps: true)

        #expect(fixture.analytics.startCount == 0)
        #expect(fixture.analytics.stopCount == 1)
        #expect(fixture.analytics.events.isEmpty)
        #expect(fixture.store.stored == .initial)
    }

    @Test func onlyTheFirstDecisionToStayOffReachesTheProvider() {
        let fixture = Fixture()
        fixture.reporter.apply(consent: .undecided, remote: .defaults)
        fixture.reporter.apply(consent: .denied, remote: .defaults)
        #expect(fixture.analytics.stopCount == 1)
        #expect(fixture.analytics.startCount == 0)
    }

    @Test func theRemoteSwitchOverridesConsent() {
        let fixture = Fixture()
        fixture.reporter.apply(consent: .granted, remote: RemoteSettings(isAnalyticsEnabled: false))
        fixture.startSession()
        #expect(fixture.analytics.events.isEmpty)

        fixture.reporter.apply(consent: .granted, remote: .defaults)
        #expect(fixture.reporter.isEnabled)
        #expect(fixture.analytics.startCount == 1)
    }

    @Test func optingOutStopsAndForgets() {
        let fixture = Fixture()
        fixture.optIn()
        fixture.startSession()
        fixture.reporter.apply(consent: .denied, remote: .defaults)
        fixture.endSession()

        #expect(fixture.analytics.stopCount == 1)
        #expect(!fixture.analytics.eventNames.contains("session_ended"))
        #expect(fixture.store.stored == .initial)
    }

    // MARK: Events

    @Test func optingInSendsASettingsSnapshotWithContext() throws {
        let fixture = Fixture()
        fixture.launchAtLogin.status = .enabled
        fixture.optIn()

        let snapshot = try #require(fixture.analytics.events.first)
        #expect(snapshot.name == "settings_snapshot")
        #expect(snapshot.properties["launches_at_login"] == .bool(true))
        #expect(snapshot.properties["shortcut"] == .string("default"))
        #expect(snapshot.properties["app_language"] == .string("en"))
    }

    @Test func aSessionReportsItsStartDayAndEnd() throws {
        let fixture = Fixture()
        fixture.optIn()
        fixture.startSession()
        fixture.endSession()

        #expect(fixture.analytics.eventNames == ["settings_snapshot", "session_started", "active_day", "session_ended"])
        let ended = try #require(fixture.analytics.events.last)
        #expect(ended.properties["end_reason"] == .string("stopped"))
        #expect(ended.properties["active_minutes"] == .int(91))
        #expect(ended.properties["nudge_count"] == .int(12))
        #expect(!fixture.store.stored.hasOpenSession)
    }

    @Test func activeDayIsSentOncePerDay() {
        let fixture = Fixture()
        fixture.optIn()
        fixture.startSession()
        fixture.endSession()
        fixture.startSession()
        fixture.endSession()

        #expect(fixture.analytics.eventNames.filter { $0 == "active_day" }.count == 1)
    }

    @Test func aSessionLeftRunningCountsTheNextDay() async {
        let fixture = Fixture()
        fixture.optIn()
        fixture.startSession()
        await fixture.settle()

        fixture.clock.advance(by: .seconds(18 * 60 * 60))
        await fixture.settle()

        #expect(fixture.analytics.eventNames.filter { $0 == "active_day" }.count == 2)
        fixture.endSession()
        #expect(fixture.clock.pendingSleeperCount == 0)
    }

    @Test func missingAccessIsReportedAtMostOncePerDay() {
        let fixture = Fixture()
        fixture.optIn()
        fixture.reporter.handle(.accessNeeded(duringSession: false))
        fixture.reporter.handle(.accessNeeded(duringSession: true))

        let blocked = fixture.analytics.events.filter { $0.name == "permission_blocked" }
        #expect(blocked.map { $0.properties["context"] } == [.string("start")])
    }

    @Test func aSessionCutShortIsReportedAtTheNextLaunch() throws {
        let fixture = Fixture(state: UsageReportState(lastActiveDay: nil, lastAccessNeededDay: nil, lastSettingsSnapshot: nil, hasOpenSession: true))
        fixture.optIn()

        let interrupted = try #require(fixture.analytics.events.first { $0.name == "session_ended" })
        #expect(interrupted.properties["end_reason"] == .string("interrupted"))
        #expect(!fixture.store.stored.hasOpenSession)
    }

    @Test func theSettingsSnapshotIsWeekly() {
        let fixture = Fixture()
        fixture.optIn()
        fixture.startSession()
        fixture.endSession()
        #expect(fixture.analytics.eventNames.filter { $0 == "settings_snapshot" }.count == 1)

        fixture.clock.advance(by: .seconds(8 * 24 * 60 * 60))
        fixture.startSession()
        #expect(fixture.analytics.eventNames.filter { $0 == "settings_snapshot" }.count == 2)
    }

    @Test func pausesAndResumesAreOneEventEachWithTheirReason() throws {
        let fixture = Fixture()
        fixture.optIn()
        fixture.reporter.handle(.paused(.screenLocked))
        fixture.reporter.handle(.resumed(after: .screenLocked))

        let paused = try #require(fixture.analytics.events.first { $0.name == "session_paused" })
        let resumed = try #require(fixture.analytics.events.first { $0.name == "session_resumed" })
        #expect(paused.properties["reason"] == .string("screen_locked"))
        #expect(resumed.properties["after"] == .string("screen_locked"))
    }

    @Test func screenViewsUseFirebaseNames() throws {
        let fixture = Fixture()
        fixture.reporter.screenViewed(.settingsPower)
        #expect(fixture.analytics.events.isEmpty)

        fixture.optIn()
        fixture.reporter.screenViewed(.settingsPower)
        let event = try #require(fixture.analytics.events.last)
        #expect(event.name == "screen_view")
        #expect(event.properties["screen_name"] == .string("settings_power"))
        #expect(event.properties["screen_class"] == .string("settings"))
    }

    @Test func aSettingIsReportedOnceItSettles() async {
        let fixture = Fixture()
        fixture.optIn()
        var preferences = NudgePreferences.default
        for points in [10, 20, 30, 40] {
            let old = preferences
            preferences.configuration.movement.distance = .clamped(points: points)
            fixture.reporter.preferencesChanged(from: old, to: preferences)
            fixture.clock.advance(by: .milliseconds(500))
            await fixture.settle()
        }
        #expect(!fixture.analytics.eventNames.contains("setting_changed"))

        fixture.clock.advance(by: UsageReporter.settingsSettleDelay)
        await fixture.settle()
        let changes = fixture.analytics.events.filter { $0.name == "setting_changed" }
        #expect(changes.count == 1)
        #expect(changes.first?.properties["setting"] == .string("distance"))
        #expect(changes.first?.properties["value"] == .string("40"))
    }

    @Test func onlyChangedPreferencesAreReported() async {
        let fixture = Fixture()
        fixture.optIn()
        var new = NudgePreferences.default
        new.appearance.theme = .dark
        new.automation.pauseOnBatteryPower = true
        new.hasSeenMenuBarTip = true
        fixture.reporter.preferencesChanged(from: .default, to: new)
        fixture.reporter.settingChanged(.launchAtLogin, to: .bool(true))
        fixture.clock.advance(by: UsageReporter.settingsSettleDelay)
        await fixture.settle()

        let settings = fixture.analytics.events.filter { $0.name == "setting_changed" }.compactMap { $0.properties["setting"] }
        #expect(settings == [.string("launch_at_login"), .string("pause_on_battery_power"), .string("theme")])
    }

    @Test func pendingSettingsAreDroppedWhenStatisticsTurnOff() async {
        let fixture = Fixture()
        fixture.optIn()
        fixture.reporter.settingChanged(.theme, to: .string("dark"))
        fixture.reporter.apply(consent: .denied, remote: .defaults)
        fixture.clock.advance(by: UsageReporter.settingsSettleDelay)
        await fixture.settle()

        #expect(!fixture.analytics.eventNames.contains("setting_changed"))
    }

    @Test func onboardingIsReportedWithItsOutcome() throws {
        let fixture = Fixture()
        fixture.optIn()
        fixture.reporter.onboardingCompleted(accessibilityGranted: false, finishedAllSteps: true)

        let event = try #require(fixture.analytics.events.last)
        #expect(event.name == "onboarding_completed")
        #expect(event.properties["accessibility_granted"] == .bool(false))
        #expect(event.properties["finished_all_steps"] == .bool(true))
    }
}

@Suite("Analytics policy")
struct AnalyticsPolicyTests {
    @Test func consentIsNeededInTheEEAUKAndSwitzerland() {
        for region in ["DE", "fr", "NO", "GB", "CH"] {
            #expect(AnalyticsPolicy(regionCode: region).requiresExplicitConsent, "\(region)")
        }
        for region in ["US", "GE", "JP"] {
            #expect(!AnalyticsPolicy(regionCode: region).requiresExplicitConsent, "\(region)")
        }
        #expect(AnalyticsPolicy(regionCode: nil).requiresExplicitConsent)
    }

    @Test func onlyAnUntouchedSwitchDependsOnTheRegion() {
        let optIn = AnalyticsPolicy(requiresExplicitConsent: true)
        let optOut = AnalyticsPolicy(requiresExplicitConsent: false)
        #expect(!optIn.allowsCollection(.undecided))
        #expect(optOut.allowsCollection(.undecided))
        #expect(optIn.allowsCollection(.granted) && optOut.allowsCollection(.granted))
        #expect(!optIn.allowsCollection(.denied) && !optOut.allowsCollection(.denied))
    }
}

@Suite("Analytics events")
struct AnalyticsEventTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()

    @Test func awakeSessionsCarryNoMovementSettings() {
        var configuration = SessionConfiguration.default
        configuration.mode = .keepAwake
        let event = AnalyticsEvent.sessionStarted(configuration, keepAwake: .default, at: Date(timeIntervalSince1970: 0), calendar: calendar)

        #expect(event.properties["interval"] == nil)
        #expect(event.properties["style"] == nil)
        #expect(event.properties["keeps_display_on"] == .bool(false))
        #expect(event.properties["local_hour"] == .int(0))
    }

    @Test func customValuesAreNotSentExactly() {
        var configuration = SessionConfiguration.default
        configuration.mode = .moveCursor
        configuration.movement.interval = .clamped(seconds: 47)
        configuration.duration = .length(.clamped(minutes: 47))
        let event = AnalyticsEvent.sessionStarted(configuration, keepAwake: .default, at: Date(), calendar: calendar)

        #expect(event.properties["interval"] == .string("custom"))
        #expect(event.properties["duration"] == .string("custom"))
        #expect(event.properties["keeps_display_on"] == nil)
    }

    @Test func presetsAreNamed() {
        var configuration = SessionConfiguration.default
        configuration.duration = .length(.clamped(minutes: 60))
        let event = AnalyticsEvent.sessionStarted(configuration, keepAwake: .default, at: Date(), calendar: calendar)

        #expect(event.properties["interval"] == .string("60s"))
        #expect(event.properties["duration"] == .string("60m"))
    }

    @Test func valuesReadPlainlyInTheLog() {
        #expect("\(AnalyticsValue.string("en"))" == "en")
        #expect("\(AnalyticsValue.int(91))" == "91")
        #expect("\(AnalyticsValue.bool(true))" == "true")
    }

    @Test func failuresNameTheirCause() {
        let summary = SessionSummary(mode: .keepAwake, startDate: Date(), endDate: Date(), activeDuration: .zero, movementCount: 0)
        let event = AnalyticsEvent.sessionEnded(summary, reason: .failed(.sleepPreventionUnavailable))

        #expect(event.properties["failure"] == .string("sleep_prevention_unavailable"))
        #expect(event.properties["nudge_count"] == nil)
    }
}
