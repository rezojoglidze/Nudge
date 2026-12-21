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
            case .start: .localized("Start session")
            case .pause: .localized("Pause")
            case .resume: .localized("Resume")
            case .grantAccess: .localized("Allow Access…")
            case .startAgain: .localized("Start again")
            case .retry: .localized("Try again")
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

    /// Setup and a live session are different tasks, so the panel shows one of them.
    public enum Content: Equatable, Sendable {
        case setup
        case live
        case completed
    }

    /// Where Settings should open. The composition root maps these to its panes.
    public enum SettingsDestination: Equatable, Sendable {
        case lastViewed
        case shortcuts
        case about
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
    private let onOpenSettings: @MainActor (SettingsDestination) -> Void
    private let usage: (any UsageRecording)?
    /// The screen last reported while the panel has been open, so re-renders don't report it again.
    @ObservationIgnored private var reportedScreen: AnalyticsScreen?

    public private(set) var isPresented = false
    /// The path editor under the illustration.
    public private(set) var isEditingPath = false
    /// The inline seconds field for a custom interval.
    public private(set) var isEditingInterval = false
    /// The editors a live session still allows: movement, timing and display.
    public private(set) var isAdjustingSession = false
    public private(set) var isAccessibilityTrusted: Bool
    /// Kept as a result rather than text, so the message follows a language change.
    private var pointerTestResult: PreviewResult?
    /// Set when a presentation showed the one-time menu bar tip, so closing the panel retires it.
    @ObservationIgnored private var showedMenuBarTip = false
    private var prefersCustomDuration: Bool
    private var invalidIntervalText: String?

    public init(
        engine: SessionEngine,
        preferences: PreferencesController,
        permissions: any AccessibilityPermissionProviding,
        shortcuts: any GlobalShortcutRegistering,
        onQuit: @escaping @MainActor () -> Void,
        onOpenSettings: @escaping @MainActor (SettingsDestination) -> Void = { _ in },
        usage: (any UsageRecording)? = nil
    ) {
        self.engine = engine
        self.preferences = preferences
        self.permissions = permissions
        self.shortcuts = shortcuts
        self.onQuit = onQuit
        self.onOpenSettings = onOpenSettings
        self.usage = usage
        isAccessibilityTrusted = permissions.isTrusted
        if case .length(let length) = preferences.configuration.duration {
            prefersCustomDuration = !length.isPreset
        } else {
            prefersCustomDuration = false
        }
    }

    // MARK: - Session state

    public var phase: SessionPhase { engine.phase }

    public var content: Content {
        if engine.activeSession != nil { return .live }
        return phase == .completed ? .completed : .setup
    }

    public var canStop: Bool { engine.activeSession != nil }
    public var isMoving: Bool { engine.isMoving }
    public var shortcutText: String? { shortcuts.activeShortcut?.displayString }

    /// The header shows a status only while a session exists; setup explains itself.
    public var headerStatus: (title: String, tone: StatusTone)? {
        guard engine.activeSession != nil else { return nil }
        return (phase.title, phase.tone)
    }

    /// Pointer access is missing for a session that would move the pointer. Awake doesn't need it.
    public var needsAccess: Bool {
        guard engine.activeSession == nil, configuration.mode.movesCursor else { return false }
        return phase == .permissionRequired || !isAccessibilityTrusted
    }

    public var failureMessage: String? {
        if case .failed(let failure) = phase { failure.message } else { nil }
    }

    public var primaryAction: PrimaryAction {
        switch phase {
        case .ready: needsAccess ? .grantAccess : .start
        case .running, .waitingForIdle: .pause
        case .paused: .resume
        case .permissionRequired: engine.activeSession != nil || configuration.mode.movesCursor ? .grantAccess : .start
        case .completed: .startAgain
        case .failed: needsAccess ? .grantAccess : .retry
        }
    }

    /// The global shortcut starts a session too, so Start shows it.
    public var primaryShortcutHint: String? {
        primaryAction == .start || primaryAction == .startAgain ? shortcutText : nil
    }

    /// Whether the countdown needs to tick: only while the panel is visible and time is moving.
    public var isCountdownLive: Bool { isPresented && phase == .running }

    /// A moment the countdown's second boundaries align to.
    public var countdownAnchor: Date? {
        guard let timing = engine.timing() else { return nil }
        let reference = Self.displayedDeadline(timing)
        return reference.map { Date().addingTimeInterval($0.timeInterval) }
    }

    public func hero() -> HeroPresentation {
        HeroPresenter.presentation(for: HeroPresenter.Input(
            phase: phase,
            configuration: configuration,
            session: engine.activeSession,
            timing: engine.timing()
        ))
    }

    /// "Nudge stays in your menu bar", once, until it's dismissed or the panel that showed it closes.
    public var showsMenuBarTip: Bool {
        !preferences.preferences.hasSeenMenuBarTip && content == .setup
    }

    public func dismissMenuBarTip() {
        showedMenuBarTip = false
        preferences.update { $0.hasSeenMenuBarTip = true }
    }

    public var completionSummary: String {
        engine.completedSummary.map(HeroPresenter.summaryText) ?? .localized("Your session has ended.")
    }

    // MARK: - Configuration

    private var configuration: SessionConfiguration { preferences.configuration }

    public var movementControlsEnabled: Bool {
        (engine.activeSession?.mode ?? configuration.mode).movesCursor
    }

    public var distanceEnabled: Bool { movementControlsEnabled && style.usesDistance }

    public var mode: ActivityMode {
        get { engine.activeSession?.mode ?? configuration.mode }
        set {
            guard engine.activeSession == nil, newValue != configuration.mode else { return }
            isEditingPath = false
            isEditingInterval = false
            pointerTestResult = nil
            updateConfiguration { $0.mode = newValue }
        }
    }

    public func useAwake() {
        mode = .keepAwake
    }

    public var sessionModeTitle: String { mode.title }

    // MARK: Path

    public var style: MovementStyle {
        get { configuration.movement.style }
        set {
            pointerTestResult = nil
            updateMovement { $0.style = newValue }
        }
    }

    public var distance: Double {
        get { Double(configuration.movement.distance.points) }
        set {
            pointerTestResult = nil
            updateMovement { $0.distance = .clamped(points: Int(newValue.rounded())) }
        }
    }

    public var distancePoints: Int { configuration.movement.distance.points }

    public var distanceRange: ClosedRange<Double> {
        Double(MovementDistance.range.lowerBound)...Double(MovementDistance.range.upperBound)
    }

    public var distanceLabel: String { configuration.movement.distance.label }

    /// What the illustration says the pointer travels: Subtle always moves one point.
    public var travelLabel: String { style.distanceLabel(configuration.movement.distance) }

    public var movementSummary: String {
        [style.title, travelLabel, .localized("every \(configuration.movement.interval.shortLabel)")].joined(separator: " · ")
    }

    public func toggleEditingPath() {
        isEditingPath.toggle()
        if !isEditingPath { pointerTestResult = nil }
    }

    public func toggleAdjustingSession() {
        isAdjustingSession.toggle()
        if !isAdjustingSession {
            finishEditingInterval()
            pointerTestResult = nil
        }
    }

    // MARK: Interval

    public var intervalSelection: IntervalOption {
        get {
            let interval = configuration.movement.interval
            return preferences.prefersCustomInterval || !interval.isPreset ? .custom : .preset(interval)
        }
        set {
            invalidIntervalText = nil
            switch newValue {
            case .preset(let interval):
                isEditingInterval = false
                preferences.prefersCustomInterval = false
                updateMovement { $0.interval = interval }
            case .custom:
                isEditingInterval = true
                preferences.prefersCustomInterval = true
            }
        }
    }

    public var intervalValueLabel: String { configuration.movement.interval.valueLabel }

    public var showsCustomIntervalEditor: Bool { intervalSelection == .custom && isEditingInterval }
    public var showsEditIntervalLink: Bool { intervalSelection == .custom && !isEditingInterval }

    public func editCustomInterval() {
        isEditingInterval = true
    }

    public func finishEditingInterval() {
        invalidIntervalText = nil
        isEditingInterval = false
    }

    public var customIntervalText: String {
        get { invalidIntervalText ?? String(configuration.movement.interval.seconds) }
        set {
            guard let seconds = Int(newValue), let interval = try? MovementInterval(seconds: seconds) else {
                invalidIntervalText = newValue
                return
            }
            invalidIntervalText = nil
            preferences.prefersCustomInterval = true
            updateMovement { $0.interval = interval }
        }
    }

    public var intervalError: String? {
        guard intervalSelection == .custom, invalidIntervalText != nil else { return nil }
        let range = MovementInterval.range
        return .localized("Enter a whole number from \(range.lowerBound) to \(range.upperBound) seconds.")
    }

    public func label(for option: IntervalOption) -> String {
        switch option {
        case .preset(let interval): interval.valueLabel
        case .custom: .localized("Custom…")
        }
    }

    public func incrementCustomInterval() {
        invalidIntervalText = nil
        preferences.prefersCustomInterval = true
        let seconds = configuration.movement.interval.seconds
        updateMovement { $0.interval = .clamped(seconds: seconds + Self.intervalStep(above: seconds)) }
    }

    public func decrementCustomInterval() {
        invalidIntervalText = nil
        preferences.prefersCustomInterval = true
        let seconds = configuration.movement.interval.seconds
        updateMovement { $0.interval = .clamped(seconds: seconds - Self.intervalStep(below: seconds)) }
    }

    // MARK: Duration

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

    public var durationValueLabel: String { configuration.duration.label }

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

    // MARK: Idle

    public var onlyWhenIdle: Bool {
        get { configuration.movement.onlyWhenIdle }
        set { updateMovement { $0.onlyWhenIdle = newValue } }
    }

    public var idleThreshold: IdleThreshold {
        get { configuration.movement.idleThreshold }
        set { updateMovement { $0.idleThreshold = newValue } }
    }

    public var idleThresholdOptions: [IdleThreshold] {
        let configured = idleThreshold
        return IdleThreshold.presets.contains(configured) ? IdleThreshold.presets : (IdleThreshold.presets + [configured]).sorted()
    }

    public var idleThresholdLabel: String { DurationText.spoken(idleThreshold.duration) }

    // MARK: Sleep

    public var showsSleepControls: Bool { mode.keepsAwake }

    /// "Keep display on" in the panel. Turning it off always leaves the Mac itself awake.
    public var keepsDisplayOn: Bool {
        get { preferences.preferences.keepAwake.preventDisplaySleep }
        set {
            preferences.update {
                $0.keepAwake = newValue
                    ? $0.keepAwake.settingPreventDisplaySleep(true)
                    : KeepAwakeOptions(preventSystemSleep: true, preventDisplaySleep: false)
            }
        }
    }

    public var awakeDetail: String {
        keepsDisplayOn ? .localized("Your Mac and its display stay awake.") : .localized("Your Mac stays awake. The display can sleep.")
    }

    /// The sooner real deadline. A session can end before the next nudge is due.
    static func displayedDeadline(_ timing: SessionTiming) -> Duration? {
        if let untilNext = timing.untilNextMovement, let remaining = timing.sessionRemaining, remaining <= untilNext {
            return remaining
        }
        return timing.untilNextMovement ?? timing.sessionRemaining
    }

    // MARK: - Intents

    public func performPrimaryAction() {
        if primaryAction == .grantAccess {
            requestAccessibility()
        } else {
            isEditingPath = false
            isEditingInterval = false
            engine.performPrimaryAction()
        }
    }

    public func stop() {
        isAdjustingSession = false
        engine.stop()
    }

    /// "Back to setup" after a completed session.
    public func acknowledgeCompletion() {
        engine.acknowledgeCompletion()
    }

    public func dismissFailure() {
        engine.stop()
    }

    /// Moves the real pointer once. The illustration never does.
    public func previewMovement() async {
        pointerTestResult = nil
        let result = await engine.previewMovement()
        if result == .permissionRequired {
            isAccessibilityTrusted = false
            requestAccessibility()
        }
        pointerTestResult = result
    }

    /// Why the last pointer test didn't finish, or `nil` when it did or none ran.
    public var pointerTestMessage: String? { pointerTestResult?.failureMessage }

    public func openSettings(_ destination: SettingsDestination) {
        onOpenSettings(destination)
    }

    public func quit() {
        onQuit()
    }

    public func setPresented(_ presented: Bool) {
        guard presented != isPresented else { return }
        isPresented = presented
        if presented {
            isAccessibilityTrusted = permissions.isTrusted
            engine.refreshPermissionStatus()
            showedMenuBarTip = showsMenuBarTip
            recordScreen()
        } else {
            reportedScreen = nil
            pointerTestResult = nil
            engine.acknowledgeCompletion()
            if showedMenuBarTip { dismissMenuBarTip() }
        }
    }

    /// Reports the panel's screen while it's open, once per change of what it shows.
    public func recordScreen() {
        let screen: AnalyticsScreen = switch content {
        case .setup: .panelSetup
        case .live: .panelSession
        case .completed: .panelCompleted
        }
        guard isPresented, screen != reportedScreen else { return }
        reportedScreen = screen
        usage?.screenViewed(screen)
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
