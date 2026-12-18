import Foundation
import NudgeCore
import NudgeDesignSystem
import Observation

/// State and intents for the menu bar panel. Reads session state from the engine and edits the
/// configuration through the preferences controller; it holds no business logic of its own.
@MainActor
@Observable
public final class MenuBarViewModel {
    public enum PrimaryAction: Equatable, Sendable {
        case start
        case pause
        case resume
        case grantAccess
        case startAgain
        case retry

        public var title: String {
            switch self {
            case .start: "Start"
            case .pause: "Pause"
            case .resume: "Resume"
            case .grantAccess: "Allow Access…"
            case .startAgain: "Start Again"
            case .retry: "Try Again"
            }
        }

        public var symbolName: String {
            switch self {
            case .start, .resume: "play.fill"
            case .pause: "pause.fill"
            case .grantAccess: "hand.raised.fill"
            case .startAgain: "arrow.counterclockwise"
            case .retry: "arrow.clockwise"
            }
        }
    }

    public enum IntervalOption: Hashable, Sendable {
        case preset(MovementInterval)
        case custom
    }

    public enum DurationOption: Hashable, Sendable {
        case preset(SessionLength)
        case custom
        case untilTime
        case indefinite
    }

    static let defaultCustomLength = SessionLength.clamped(minutes: 45)
    static let defaultUntilOffset: TimeInterval = 3_600

    private let engine: SessionEngine
    private let preferences: PreferencesController
    private let permissions: any AccessibilityPermissionProviding
    private let shortcuts: any GlobalShortcutRegistering
    private let onQuit: @MainActor () -> Void

    public private(set) var isPresented = false
    private var prefersCustomInterval: Bool
    private var prefersCustomDuration: Bool

    public init(
        engine: SessionEngine,
        preferences: PreferencesController,
        permissions: any AccessibilityPermissionProviding,
        shortcuts: any GlobalShortcutRegistering,
        onQuit: @escaping @MainActor () -> Void
    ) {
        self.engine = engine
        self.preferences = preferences
        self.permissions = permissions
        self.shortcuts = shortcuts
        self.onQuit = onQuit
        prefersCustomInterval = !preferences.configuration.movement.interval.isPreset
        if case .length(let length) = preferences.configuration.duration {
            prefersCustomDuration = !length.isPreset
        } else {
            prefersCustomDuration = false
        }
    }

    // MARK: - Session state

    public var phase: SessionPhase { engine.phase }

    /// Mode and duration are fixed for the lifetime of a session.
    public var isSessionLocked: Bool { engine.activeSession != nil }
    public var canStop: Bool { engine.activeSession != nil }
    public var isMoving: Bool { engine.isMoving }
    public var shortcutText: String? { shortcuts.activeShortcut?.displayString }

    public var primaryAction: PrimaryAction {
        switch phase {
        case .ready: .start
        case .running, .waitingForIdle: .pause
        case .paused: .resume
        case .permissionRequired: .grantAccess
        case .completed: .startAgain
        case .failed: .retry
        }
    }

    /// Whether the countdown needs to tick: only while the panel is visible and time is moving.
    public var isCountdownLive: Bool { isPresented && phase == .running }

    /// A moment the countdown's second boundaries align to.
    public var countdownAnchor: Date? {
        guard let timing = engine.timing() else { return nil }
        let reference = timing.untilNextMovement ?? timing.sessionRemaining
        return reference.map { Date().addingTimeInterval($0.timeInterval) }
    }

    public func hero() -> HeroPresentation {
        HeroPresenter.presentation(for: HeroPresenter.Input(
            phase: phase,
            configuration: configuration,
            session: engine.activeSession,
            timing: engine.timing(),
            summary: engine.completedSummary
        ))
    }

    // MARK: - Configuration

    private var configuration: SessionConfiguration { preferences.configuration }

    public var movementControlsEnabled: Bool {
        (engine.activeSession?.mode ?? configuration.mode).movesCursor
    }

    public var distanceEnabled: Bool { movementControlsEnabled && style.usesDistance }

    public var intervalOptions: [IntervalOption] {
        MovementInterval.presets.map(IntervalOption.preset) + [.custom]
    }

    public var intervalSelection: IntervalOption {
        get {
            let interval = configuration.movement.interval
            return prefersCustomInterval || !interval.isPreset ? .custom : .preset(interval)
        }
        set {
            switch newValue {
            case .preset(let interval):
                prefersCustomInterval = false
                updateMovement { $0.interval = interval }
            case .custom:
                prefersCustomInterval = true
            }
        }
    }

    public var customIntervalLabel: String { configuration.movement.interval.shortLabel }

    public func label(for option: IntervalOption) -> String {
        switch option {
        case .preset(let interval): interval.shortLabel
        case .custom: "Custom"
        }
    }

    public func accessibilityName(for option: IntervalOption) -> String {
        switch option {
        case .preset(let interval): DurationText.spoken(interval.duration)
        case .custom: "Custom"
        }
    }

    public func incrementCustomInterval() {
        let seconds = configuration.movement.interval.seconds
        updateMovement { $0.interval = .clamped(seconds: seconds + Self.intervalStep(above: seconds)) }
    }

    public func decrementCustomInterval() {
        let seconds = configuration.movement.interval.seconds
        updateMovement { $0.interval = .clamped(seconds: seconds - Self.intervalStep(below: seconds)) }
    }

    public var durationSelection: DurationOption {
        get {
            switch configuration.duration {
            case .indefinite: .indefinite
            case .until: .untilTime
            case .length(let length): prefersCustomDuration || !length.isPreset ? .custom : .preset(length)
            }
        }
        set {
            prefersCustomDuration = newValue == .custom
            switch newValue {
            case .preset(let length):
                updateConfiguration { $0.duration = .length(length) }
            case .custom:
                if case .length = configuration.duration { return }
                updateConfiguration { $0.duration = .length(Self.defaultCustomLength) }
            case .untilTime:
                guard durationSelection != .untilTime else { return }
                let time = TimeOfDay(date: Date().addingTimeInterval(Self.defaultUntilOffset))
                updateConfiguration { $0.duration = .until(time) }
            case .indefinite:
                updateConfiguration { $0.duration = .indefinite }
            }
        }
    }

    public var customDurationLabel: String {
        guard case .length(let length) = configuration.duration else { return "" }
        return length.label
    }

    public func incrementCustomDuration() {
        guard case .length(let length) = configuration.duration else { return }
        let minutes = length.minutes + Self.durationStep(above: length.minutes)
        updateConfiguration { $0.duration = .length(.clamped(minutes: minutes)) }
    }

    public func decrementCustomDuration() {
        guard case .length(let length) = configuration.duration else { return }
        let minutes = length.minutes - Self.durationStep(below: length.minutes)
        updateConfiguration { $0.duration = .length(.clamped(minutes: minutes)) }
    }

    public var untilTime: Date {
        get {
            guard case .until(let time) = configuration.duration else { return Date() }
            return time.date(on: Date())
        }
        set {
            updateConfiguration { $0.duration = .until(TimeOfDay(date: newValue)) }
        }
    }

    public var mode: ActivityMode {
        get { engine.activeSession?.mode ?? configuration.mode }
        set { updateConfiguration { $0.mode = newValue } }
    }

    public var style: MovementStyle {
        get { configuration.movement.style }
        set { updateMovement { $0.style = newValue } }
    }

    public var distance: Double {
        get { Double(configuration.movement.distance.points) }
        set { updateMovement { $0.distance = .clamped(points: Int(newValue.rounded())) } }
    }

    public var distanceRange: ClosedRange<Double> {
        Double(MovementDistance.range.lowerBound)...Double(MovementDistance.range.upperBound)
    }

    public var distanceLabel: String { "\(configuration.movement.distance.points) pt" }

    public var onlyWhenIdle: Bool {
        get { configuration.movement.onlyWhenIdle }
        set { updateMovement { $0.onlyWhenIdle = newValue } }
    }

    // MARK: - Intents

    public func performPrimaryAction() {
        if primaryAction == .grantAccess {
            requestAccessibility()
        } else {
            engine.performPrimaryAction()
        }
    }

    public func stop() {
        engine.stop()
    }

    public func previewMovement() async {
        if await engine.previewMovement() == .permissionRequired {
            requestAccessibility()
        }
    }

    public func quit() {
        onQuit()
    }

    public func setPresented(_ presented: Bool) {
        guard presented != isPresented else { return }
        isPresented = presented
        if presented {
            engine.refreshPermissionStatus()
        } else {
            engine.acknowledgeCompletion()
        }
    }

    // MARK: - Helpers

    private func requestAccessibility() {
        permissions.requestAccess()
        permissions.openSystemSettings()
    }

    private func updateConfiguration(_ change: (inout SessionConfiguration) -> Void) {
        preferences.update { change(&$0.configuration) }
    }

    private func updateMovement(_ change: (inout MovementConfiguration) -> Void) {
        preferences.update { change(&$0.configuration.movement) }
    }

    static func intervalStep(above seconds: Int) -> Int {
        switch seconds {
        case ..<60: 5
        case ..<300: 15
        case ..<900: 60
        default: 300
        }
    }

    static func intervalStep(below seconds: Int) -> Int {
        intervalStep(above: seconds - 1)
    }

    static func durationStep(above minutes: Int) -> Int {
        switch minutes {
        case ..<60: 5
        case ..<240: 15
        default: 30
        }
    }

    static func durationStep(below minutes: Int) -> Int {
        durationStep(above: minutes - 1)
    }
}
