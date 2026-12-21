import CoreGraphics
import NudgeCore

@MainActor
public final class MockCursor: CursorControlling {
    public var location: CGPoint? = CGPoint(x: 700, y: 450)
    public var displays: [CGRect] = [CGRect(x: 0, y: 0, width: 1440, height: 900)]
    public var isMouseButtonPressed = false
    public var result: CursorMoveResult = .completed
    /// Runs during each movement, to simulate events that happen while the pointer moves.
    public var onMove: (@MainActor () -> Void)?
    public private(set) var movedPaths: [[CGPoint]] = []

    public init() {}

    public var moveCount: Int { movedPaths.count }

    public func currentLocation() -> CGPoint? { location }
    public func displayBounds() -> [CGRect] { displays }

    public func move(along path: [CGPoint]) async -> CursorMoveResult {
        movedPaths.append(path)
        onMove?()
        return result
    }
}

@MainActor
public final class MockActivityMonitor: UserActivityMonitoring {
    private let clock: ManualClock
    public var lastInput: SessionInstant

    public init(clock: ManualClock) {
        self.clock = clock
        lastInput = clock.now - .seconds(3_600)
    }

    public func timeSinceLastInput() -> Duration { clock.now - lastInput }

    public func simulateInput() {
        lastInput = clock.now
    }
}

@MainActor
public final class MockPermissions: AccessibilityPermissionProviding {
    public var isTrusted = true
    public private(set) var requestCount = 0
    public private(set) var openSettingsCount = 0

    public init() {}

    public func requestAccess() { requestCount += 1 }
    public func openSystemSettings() { openSettingsCount += 1 }
}

@MainActor
public final class MockSleepPreventer: SleepPreventing {
    public private(set) var currentRequest = SleepPreventionRequest.none
    public private(set) var releaseAllCount = 0
    /// Thrown for any request that would create an assertion.
    public var failure: SleepPreventionError?

    public init() {}

    public func apply(_ request: SleepPreventionRequest) throws(SleepPreventionError) {
        if let failure, request != .none { throw failure }
        currentRequest = request
    }

    public func releaseAll() {
        releaseAllCount += 1
        currentRequest = .none
    }
}

@MainActor
public final class MockPowerMonitor: PowerSourceMonitoring {
    public private(set) var currentStatus: PowerStatus
    private var handler: (@MainActor (PowerStatus) -> Void)?

    public init(status: PowerStatus = .externalPower) {
        currentStatus = status
    }

    public var isMonitoring: Bool { handler != nil }

    public func startMonitoring(_ onChange: @escaping @MainActor (PowerStatus) -> Void) { handler = onChange }
    public func stopMonitoring() { handler = nil }

    public func simulate(_ status: PowerStatus) {
        currentStatus = status
        handler?(status)
    }
}

@MainActor
public final class MockSystemEvents: SystemEventMonitoring {
    private var handler: (@MainActor (SystemEvent) -> Void)?

    public init() {}

    public var isMonitoring: Bool { handler != nil }

    public func startMonitoring(_ handler: @escaping @MainActor (SystemEvent) -> Void) { self.handler = handler }
    public func stopMonitoring() { handler = nil }

    public func send(_ event: SystemEvent) { handler?(event) }
}

@MainActor
public final class MockNotifier: SessionNotifying {
    public private(set) var authorizationRequestCount = 0
    public private(set) var completedSummaries: [SessionSummary] = []

    public init() {}

    public func requestAuthorizationIfNeeded() async { authorizationRequestCount += 1 }
    public func notifySessionCompleted(_ summary: SessionSummary) async { completedSummaries.append(summary) }
}

@MainActor
public final class InMemoryPreferencesStore: PreferencesStoring {
    public private(set) var stored: NudgePreferences
    public private(set) var saveCount = 0

    public init(_ preferences: NudgePreferences = .default) {
        stored = preferences
    }

    public func load() -> NudgePreferences { stored }

    public func save(_ preferences: NudgePreferences) {
        stored = preferences
        saveCount += 1
    }
}

@MainActor
public final class MockLaunchAtLogin: LaunchAtLoginControlling {
    public struct Failure: Error {}

    public var status: LaunchAtLoginStatus = .disabled
    public var shouldFail = false
    public private(set) var openSettingsCount = 0

    public init() {}

    public func setEnabled(_ enabled: Bool) throws {
        if shouldFail { throw Failure() }
        status = enabled ? .enabled : .disabled
    }

    public func openSystemSettings() { openSettingsCount += 1 }
}

@MainActor
public final class MockShortcutRegistrar: GlobalShortcutRegistering {
    public private(set) var activeShortcut: GlobalShortcut?
    public var onTrigger: (@MainActor () -> Void)?
    public var failure: ShortcutRegistrationError?

    public init() {}

    public func register(_ shortcut: GlobalShortcut?) throws(ShortcutRegistrationError) {
        if let failure, shortcut != nil { throw failure }
        activeShortcut = shortcut
    }
}

@MainActor
public final class MockAnalytics: AnalyticsTracking {
    public private(set) var events: [AnalyticsEvent] = []
    public private(set) var startCount = 0
    public private(set) var stopCount = 0

    public init() {}

    public var eventNames: [String] { events.map(\.name) }

    public func start() { startCount += 1 }
    public func stop() { stopCount += 1 }
    public func track(_ event: AnalyticsEvent) { events.append(event) }
}

@MainActor
public final class InMemoryUsageStateStore: UsageStateStoring {
    public private(set) var stored: UsageReportState

    public init(_ state: UsageReportState = .initial) {
        stored = state
    }

    public func load() -> UsageReportState { stored }
    public func save(_ state: UsageReportState) { stored = state }
}

@MainActor
public final class MockUsageRecorder: UsageRecording {
    public private(set) var screens: [AnalyticsScreen] = []
    public private(set) var settings: [(AnalyticsSetting, AnalyticsValue)] = []

    public init() {}

    public func screenViewed(_ screen: AnalyticsScreen) { screens.append(screen) }
    public func settingChanged(_ setting: AnalyticsSetting, to value: AnalyticsValue) { settings.append((setting, value)) }
}
