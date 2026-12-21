import Carbon.HIToolbox
import Foundation
@testable import NudgeCore
@testable import NudgeServices
import Testing

@Suite("UserDefaults preferences store")
@MainActor
struct UserDefaultsPreferencesStoreTests {
    private func makeDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: "NudgeServicesTests.\(UUID().uuidString)"))
    }

    @Test func returnsDefaultsWhenNothingIsStored() throws {
        let store = UserDefaultsPreferencesStore(defaults: try makeDefaults())
        #expect(store.load() == .default)
    }

    @Test func savedPreferencesLoadBack() throws {
        let defaults = try makeDefaults()
        var preferences = NudgePreferences.default
        preferences.configuration.movement.style = .circular
        preferences.appearance.theme = .dark
        preferences.shortcut = nil

        UserDefaultsPreferencesStore(defaults: defaults).save(preferences)

        #expect(UserDefaultsPreferencesStore(defaults: defaults).load() == preferences)
    }

    @Test func unreadableDataFallsBackToDefaults() throws {
        let defaults = try makeDefaults()
        defaults.set(Data("not json".utf8), forKey: UserDefaultsPreferencesStore.defaultKey)
        #expect(UserDefaultsPreferencesStore(defaults: defaults).load() == .default)
    }
}

@Suite("Logging analytics")
@MainActor
struct LoggingAnalyticsServiceTests {
    @MainActor
    private final class Spy: AnalyticsTracking {
        var calls: [String] = []
        func start() { calls.append("start") }
        func stop() { calls.append("stop") }
        func track(_ event: AnalyticsEvent) { calls.append(event.name) }
    }

    @Test func everythingReachesTheProviderAfterBeingLogged() {
        let spy = Spy()
        let service = LoggingAnalyticsService(forwardingTo: spy)
        service.start()
        service.track(AnalyticsEvent.activeDay)
        service.stop()
        #expect(spy.calls == ["start", "active_day", "stop"])
    }

    @Test func eventsArePrintedAsATreeWithAlignedValues() {
        let event = AnalyticsEvent.accessNeeded(duringSession: false).adding(["is_laptop": .bool(true)])
        #expect(LoggingAnalyticsService.describe(event) == """
        [Analytics] permission_blocked
          ├ context   : start
          └ is_laptop : true
        """)
        #expect(LoggingAnalyticsService.describe(.activeDay) == "[Analytics] active_day")
    }
}

@Suite("Usage state store")
@MainActor
struct UserDefaultsUsageStateStoreTests {
    @Test func savedStateLoadsBackAndBadDataStartsFresh() throws {
        let defaults = try #require(UserDefaults(suiteName: "NudgeServicesTests.\(UUID().uuidString)"))
        let store = UserDefaultsUsageStateStore(defaults: defaults)
        #expect(store.load() == .initial)

        let state = UsageReportState(lastActiveDay: "2026-12-22", lastAccessNeededDay: nil, lastSettingsSnapshot: Date(timeIntervalSince1970: 0), hasOpenSession: true)
        store.save(state)
        #expect(UserDefaultsUsageStateStore(defaults: defaults).load() == state)

        defaults.set(Data("not json".utf8), forKey: UserDefaultsUsageStateStore.defaultKey)
        #expect(store.load() == .initial)
    }
}

@Suite("Power source parsing")
struct PowerStatusParserTests {
    private let battery: [String: Any] = ["Type": "InternalBattery", "Current Capacity": 42, "Max Capacity": 100]

    @Test func desktopMacsHaveNoBattery() {
        let status = PowerStatusParser.status(providingSource: "AC Power", descriptions: [])
        #expect(status == .externalPower)
    }

    @Test func dischargingLaptopReportsLevel() {
        let status = PowerStatusParser.status(providingSource: "Battery Power", descriptions: [battery])
        #expect(status == PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 42))
    }

    @Test func chargingLaptopIsNotOnBattery() {
        let status = PowerStatusParser.status(providingSource: "AC Power", descriptions: [battery])
        #expect(!status.isOnBatteryPower)
        #expect(status.batteryLevel == 42)
    }

    @Test func levelIsAPercentageOfMaximumCapacity() {
        let description: [String: Any] = ["Type": "InternalBattery", "Current Capacity": 3_000, "Max Capacity": 4_000]
        #expect(PowerStatusParser.status(providingSource: "Battery Power", descriptions: [description]).batteryLevel == 75)
    }

    @Test func upsAndAccessoriesAreIgnored() {
        let ups: [String: Any] = ["Type": "UPS", "Current Capacity": 10, "Max Capacity": 100]
        let status = PowerStatusParser.status(providingSource: "AC Power", descriptions: [ups])
        #expect(!status.hasBattery)
    }
}

@Suite("Carbon modifier mapping")
struct CarbonModifiersTests {
    @Test func everyModifierMapsToItsCarbonFlag() {
        #expect(CarbonModifiers.flags(for: .command) == UInt32(cmdKey))
        #expect(CarbonModifiers.flags(for: .option) == UInt32(optionKey))
        #expect(CarbonModifiers.flags(for: .control) == UInt32(controlKey))
        #expect(CarbonModifiers.flags(for: .shift) == UInt32(shiftKey))
    }

    @Test func combinedModifiersAreUnioned() {
        let flags = CarbonModifiers.flags(for: GlobalShortcut.default.modifiers)
        #expect(flags == UInt32(cmdKey | optionKey | controlKey))
    }
}

@Suite("Session summary copy")
struct SessionSummaryFormatterTests {
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    @Test func movementSessionsMentionNudges() {
        let summary = SessionSummary(mode: .both, startDate: start, endDate: start, activeDuration: .seconds(5_400), movementCount: 42)
        let body = SessionSummaryFormatter.notificationBody(for: summary)
        #expect(body.contains("42 nudges"))
        #expect(body.contains("1 hour"))
    }

    @Test func singularNudge() {
        let summary = SessionSummary(mode: .moveCursor, startDate: start, endDate: start, activeDuration: .seconds(60), movementCount: 1)
        #expect(SessionSummaryFormatter.notificationBody(for: summary).contains("1 nudge."))
    }

    @Test func keepAwakeSessionsDoNotMentionNudges() {
        let summary = SessionSummary(mode: .keepAwake, startDate: start, endDate: start, activeDuration: .seconds(1_800), movementCount: 0)
        let body = SessionSummaryFormatter.notificationBody(for: summary)
        #expect(!body.contains("nudge"))
        #expect(body.contains("stayed awake"))
    }
}

@Suite("Single instance")
struct InstanceCoordinatorTests {
    private typealias Instance = InstanceCoordinator.Instance
    private let now = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test func theFirstCopyKeepsRunning() {
        let first = Instance(processIdentifier: 40, launchDate: now)
        let second = Instance(processIdentifier: 41, launchDate: now.addingTimeInterval(5))
        #expect(InstanceCoordinator.earlierInstance(among: [first, second], than: second) == first)
        #expect(InstanceCoordinator.earlierInstance(among: [first, second], than: first) == nil)
    }

    @Test func aCopyAloneIsNeverADuplicate() {
        let only = Instance(processIdentifier: 40, launchDate: now)
        #expect(InstanceCoordinator.earlierInstance(among: [only], than: only) == nil)
        #expect(InstanceCoordinator.earlierInstance(among: [], than: only) == nil)
    }

    @Test func simultaneousLaunchesAgreeOnOneSurvivor() {
        let low = Instance(processIdentifier: 40, launchDate: now)
        let high = Instance(processIdentifier: 52, launchDate: now)
        #expect(InstanceCoordinator.earlierInstance(among: [low, high], than: high) == low)
        #expect(InstanceCoordinator.earlierInstance(among: [low, high], than: low) == nil)
    }

    @Test func theEarliestOfSeveralCopiesIsChosen() {
        let current = Instance(processIdentifier: 60, launchDate: now.addingTimeInterval(9))
        let older = Instance(processIdentifier: 70, launchDate: now)
        let newer = Instance(processIdentifier: 30, launchDate: now.addingTimeInterval(3))
        #expect(InstanceCoordinator.earlierInstance(among: [newer, current, older], than: current) == older)
    }

    @Test func missingLaunchDatesFallBackToProcessOrder() {
        let unknown = Instance(processIdentifier: 12, launchDate: nil)
        let current = Instance(processIdentifier: 20, launchDate: now)
        #expect(InstanceCoordinator.earlierInstance(among: [unknown], than: current) == unknown)
    }
}
