import Foundation
import NudgeCore
import NudgeDesignSystem
import Observation

/// App identity shown in About, read from the bundle by the app target.
public struct AppInfo: Equatable, Sendable {
    public let name: String
    public let version: String
    public let build: String
    public let copyright: String

    public init(name: String, version: String, build: String, copyright: String) {
        self.name = name
        self.version = version
        self.build = build
        self.copyright = copyright
    }

    public var versionLine: String { .localized("Version \(version) · Build \(build)") }
}

@MainActor
@Observable
public final class SettingsViewModel {
    public enum Pane: String, CaseIterable, Identifiable, Sendable {
        case general
        case movement
        case power
        case appearance
        case shortcuts
        case about

        public var id: Self { self }

        public var title: String {
            switch self {
            case .general: .localized("General")
            case .movement: .localized("Movement")
            case .power: .localized("Power")
            case .appearance: .localized("Appearance")
            case .shortcuts: .localized("Shortcuts")
            case .about: .localized("About")
            }
        }

        public var symbolName: String {
            switch self {
            case .general: "gearshape"
            case .movement: "cursorarrow.rays"
            case .power: "bolt"
            case .appearance: "paintpalette"
            case .shortcuts: "keyboard"
            case .about: "info.circle"
            }
        }

        /// About leads with the app's own name instead of a page title.
        public var showsTitle: Bool { self != .about }
    }

    public enum IntervalChoice: Hashable, Sendable {
        case preset(MovementInterval)
        case custom
    }

    public var selectedPane: Pane = .general {
        didSet { recordScreen() }
    }
    /// Bumped each time Settings is opened, so the window comes to the front over other apps' windows.
    public private(set) var frontRequest = 0
    public let appInfo: AppInfo
    /// `nil` in builds that can't send statistics, which then don't offer the switch.
    private let analyticsPolicy: AnalyticsPolicy?
    private let usage: (any UsageRecording)?
    @ObservationIgnored private var isVisible = false
    /// The page last reported while the window has been visible, so re-renders don't report it again.
    @ObservationIgnored private var reportedScreen: AnalyticsScreen?

    /// Why the last shortcut change failed. Kept as a reason rather than text, so messages follow a
    /// language change.
    private enum ShortcutProblem {
        case alreadyInUse
        case registrationFailed
        case releaseFailed
    }

    public private(set) var launchAtLoginStatus: LaunchAtLoginStatus
    private var launchAtLoginFailed = false
    private var shortcutProblem: ShortcutProblem?
    private(set) var isRecordingShortcut = false
    public private(set) var isAccessibilityTrusted: Bool
    private var invalidIntervalText: String?
    private var pointerTestResult: PreviewResult?

    private let preferences: PreferencesController
    private let engine: SessionEngine
    private let launchAtLogin: any LaunchAtLoginControlling
    private let shortcuts: any GlobalShortcutRegistering
    private let permissions: any AccessibilityPermissionProviding
    private let notifier: any SessionNotifying

    public init(
        preferences: PreferencesController,
        engine: SessionEngine,
        launchAtLogin: any LaunchAtLoginControlling,
        shortcuts: any GlobalShortcutRegistering,
        permissions: any AccessibilityPermissionProviding,
        notifier: any SessionNotifying,
        appInfo: AppInfo,
        analyticsPolicy: AnalyticsPolicy? = nil,
        usage: (any UsageRecording)? = nil
    ) {
        self.preferences = preferences
        self.engine = engine
        self.launchAtLogin = launchAtLogin
        self.shortcuts = shortcuts
        self.permissions = permissions
        self.notifier = notifier
        self.appInfo = appInfo
        self.analyticsPolicy = analyticsPolicy
        self.usage = usage
        launchAtLoginStatus = launchAtLogin.status
        isAccessibilityTrusted = permissions.isTrusted
    }

    private var current: NudgePreferences { preferences.preferences }

    /// Nudge opens Settings from a panel that never activates it, and macOS may refuse to activate an app
    /// while another one is in front, so the window has to bring itself forward.
    public func bringToFront() {
        frontRequest += 1
    }

    /// The window became visible or hidden. Only a visible page counts as viewed.
    public func setVisible(_ visible: Bool) {
        isVisible = visible
        if visible {
            recordScreen()
        } else {
            reportedScreen = nil
        }
    }

    private func recordScreen() {
        let screen: AnalyticsScreen = switch selectedPane {
        case .general: .settingsGeneral
        case .movement: .settingsMovement
        case .power: .settingsPower
        case .appearance: .settingsAppearance
        case .shortcuts: .settingsShortcuts
        case .about: .settingsAbout
        }
        guard isVisible, screen != reportedScreen else { return }
        reportedScreen = screen
        usage?.screenViewed(screen)
    }

    /// Re-reads state owned by macOS, which can change while Settings is closed.
    public func refresh() {
        launchAtLoginStatus = launchAtLogin.status
        isAccessibilityTrusted = permissions.isTrusted
        engine.refreshPermissionStatus()
        if isAccessibilityTrusted, pointerTestResult == .permissionRequired {
            pointerTestResult = nil
        }
    }

    // MARK: - General

    public var launchesAtLogin: Bool {
        get { launchAtLoginStatus != .disabled }
        set {
            do {
                try launchAtLogin.setEnabled(newValue)
                launchAtLoginFailed = false
            } catch {
                launchAtLoginFailed = true
            }
            launchAtLoginStatus = launchAtLogin.status
            if !launchAtLoginFailed {
                usage?.settingChanged(.launchAtLogin, to: .bool(launchesAtLogin))
            }
        }
    }

    public var launchAtLoginError: String? {
        launchAtLoginFailed ? .localized("macOS couldn’t update the login item. Try again from System Settings.") : nil
    }

    public var language: AppLanguage {
        get { current.language }
        set { preferences.update { $0.language = newValue } }
    }

    public func openLoginItemsSettings() {
        launchAtLogin.openSystemSettings()
    }

    public var notifiesOnCompletion: Bool {
        get { current.automation.notifyOnCompletion }
        set {
            preferences.update { $0.automation.notifyOnCompletion = newValue }
            if newValue {
                let notifier = notifier
                Task { await notifier.requestAuthorizationIfNeeded() }
            }
        }
    }

    public var isAnalyticsAvailable: Bool { analyticsPolicy != nil }

    /// Shows what actually happens: on by default unless the region needs consent first.
    public var sharesAnalytics: Bool {
        get { analyticsPolicy?.allowsCollection(current.analyticsConsent) ?? false }
        set { preferences.update { $0.analyticsConsent = newValue ? .granted : .denied } }
    }

    public var remembersConfiguration: Bool {
        get { current.rememberConfiguration }
        set { preferences.update { $0.rememberConfiguration = newValue } }
    }

    public func requestAccessibility() {
        permissions.requestAccess()
        permissions.openSystemSettings()
    }

    // MARK: - Movement

    public var intervalChoices: [IntervalChoice] {
        MovementInterval.presets.map(IntervalChoice.preset) + [.custom]
    }

    public var intervalChoice: IntervalChoice {
        get {
            let interval = current.configuration.movement.interval
            return preferences.prefersCustomInterval || !interval.isPreset ? .custom : .preset(interval)
        }
        set {
            clearIntervalDraft()
            switch newValue {
            case .preset(let interval):
                preferences.prefersCustomInterval = false
                updateMovement { $0.interval = interval }
            case .custom:
                preferences.prefersCustomInterval = true
            }
        }
    }

    public func title(for choice: IntervalChoice) -> String {
        switch choice {
        case .preset(let interval): DurationText.spoken(interval.duration)
        case .custom: .localized("Custom")
        }
    }

    /// Seconds for the custom interval field. Out-of-range values are rejected with an explanation.
    public var customIntervalSeconds: Int {
        get { current.configuration.movement.interval.seconds }
        set { customIntervalText = String(newValue) }
    }

    /// Keep an invalid draft editable without writing it into the session or the menu bar.
    var customIntervalText: String {
        get { invalidIntervalText ?? String(customIntervalSeconds) }
        set {
            guard let seconds = Int(newValue), let interval = try? MovementInterval(seconds: seconds) else {
                invalidIntervalText = newValue
                return
            }
            preferences.prefersCustomInterval = true
            clearIntervalDraft()
            updateMovement { $0.interval = interval }
        }
    }

    public var intervalError: String? {
        guard intervalChoice == .custom, invalidIntervalText != nil else { return nil }
        let range = MovementInterval.range
        return .localized("Enter a whole number from \(range.lowerBound) to \(range.upperBound) seconds.")
    }

    func clearIntervalDraft() {
        invalidIntervalText = nil
    }

    public var style: MovementStyle {
        get { current.configuration.movement.style }
        set {
            pointerTestResult = nil
            updateMovement { $0.style = newValue }
        }
    }

    public var distance: Double {
        get { Double(current.configuration.movement.distance.points) }
        set {
            pointerTestResult = nil
            updateMovement { $0.distance = .clamped(points: Int(newValue.rounded())) }
        }
    }

    public var distanceRange: ClosedRange<Double> {
        Double(MovementDistance.range.lowerBound)...Double(MovementDistance.range.upperBound)
    }

    public var distanceLabel: String { current.configuration.movement.distance.label }
    public var distanceEnabled: Bool { style.usesDistance }
    public var isPreviewing: Bool { engine.isMoving }

    var pointerTestError: String? { pointerTestResult?.failureMessage }

    /// What the illustration says the pointer travels: Subtle always moves one point.
    var travelLabel: String { style.distanceLabel(current.configuration.movement.distance) }
    var distancePoints: Int { current.configuration.movement.distance.points }

    var intervalMenuTitle: String {
        switch intervalChoice {
        case .preset(let interval): title(for: .preset(interval))
        case .custom: .localized("Custom")
        }
    }

    var idleThresholdLabel: String { DurationText.spoken(idleThreshold.duration) }

    /// Movement settings change a running session immediately; say so while one runs.
    var movementNote: String? {
        if !mode.movesCursor { return .localized("Saved for Move and Both. Awake doesn’t move the pointer.") }
        if isSessionActive { return .localized("Changes apply to the running session right away.") }
        return nil
    }

    public func previewMovement() async {
        pointerTestResult = nil
        let result = await engine.previewMovement()
        pointerTestResult = result
        if result == .permissionRequired {
            isAccessibilityTrusted = false
            requestAccessibility()
        }
    }

    public var onlyWhenIdle: Bool {
        get { current.configuration.movement.onlyWhenIdle }
        set { updateMovement { $0.onlyWhenIdle = newValue } }
    }

    public var idleThreshold: IdleThreshold {
        get { current.configuration.movement.idleThreshold }
        set { updateMovement { $0.idleThreshold = newValue } }
    }

    public var idleThresholdOptions: [IdleThreshold] {
        let configured = current.configuration.movement.idleThreshold
        return IdleThreshold.presets.contains(configured) ? IdleThreshold.presets : (IdleThreshold.presets + [configured]).sorted()
    }

    // MARK: - Power

    public var mode: ActivityMode {
        get { engine.activeSession?.mode ?? current.configuration.mode }
        set {
            guard !isSessionActive else { return }
            preferences.update { $0.configuration.mode = newValue }
        }
    }

    /// The mode can't change under a running session; it applies to the next one.
    public var isSessionActive: Bool { engine.activeSession != nil }

    var showsSleepOptions: Bool { mode.keepsAwake }

    var modeNote: String {
        isSessionActive ? [String.localized("Stop the session to change mode."), mode.effect].joined(separator: " ") : mode.effect
    }

    /// One keep-awake option is locked on because the other is off.
    var isSleepOptionLocked: Bool { !canTurnOffSystemSleep || !canTurnOffDisplaySleep }

    var powerStatus: String {
        guard let session = engine.activeSession else {
            return .localized("No session running. Nudge isn’t preventing sleep.")
        }
        guard !session.isPaused else { return .localized("Session paused. Nudge isn’t preventing sleep.") }
        guard session.mode.keepsAwake else { return .localized("Pointer movement only. Nudge isn’t preventing sleep.") }

        let status: String = session.isWaitingForIdle ? .localized("Waiting for idle.") : .localized("Running.")
        let effect: String
        switch (preventSystemSleep, preventDisplaySleep) {
        case (true, true): effect = .localized("Nudge is keeping your Mac and display awake.")
        case (true, false): effect = .localized("Nudge is keeping your Mac awake.")
        case (false, true): effect = .localized("Nudge is keeping your display awake.")
        case (false, false): return .localized("Nudge isn’t preventing sleep.")
        }
        return [status, effect].joined(separator: " ")
    }

    public var preventSystemSleep: Bool {
        get { current.keepAwake.preventSystemSleep }
        set { preferences.update { $0.keepAwake = $0.keepAwake.settingPreventSystemSleep(newValue) } }
    }

    public var preventDisplaySleep: Bool {
        get { current.keepAwake.preventDisplaySleep }
        set { preferences.update { $0.keepAwake = $0.keepAwake.settingPreventDisplaySleep(newValue) } }
    }

    /// At least one keep-awake option must stay on.
    public var canTurnOffSystemSleep: Bool { preventDisplaySleep }
    public var canTurnOffDisplaySleep: Bool { preventSystemSleep }

    public var pauseWhenScreenLocked: Bool {
        get { current.automation.pauseWhenScreenLocked }
        set { preferences.update { $0.automation.pauseWhenScreenLocked = newValue } }
    }

    public var pauseOnLowBattery: Bool {
        get { current.automation.pauseOnLowBattery }
        set { preferences.update { $0.automation.pauseOnLowBattery = newValue } }
    }

    public var lowBatteryThreshold: Int {
        get { current.automation.lowBatteryThreshold }
        set { preferences.update { $0.automation.lowBatteryThreshold = newValue } }
    }

    public var lowBatteryThresholdOptions: [Int] {
        let options = AutomationPreferences.lowBatteryThresholdOptions
        return options.contains(lowBatteryThreshold) ? options : (options + [lowBatteryThreshold]).sorted()
    }

    var lowBatteryThresholdLabel: String { label(forBatteryPercent: lowBatteryThreshold) }

    /// "20%", with the percent sign placed as the chosen language writes it.
    func label(forBatteryPercent percent: Int) -> String {
        (Double(percent) / 100).formatted(.percent.locale(Localization.locale))
    }

    public var pauseOnBatteryPower: Bool {
        get { current.automation.pauseOnBatteryPower }
        set { preferences.update { $0.automation.pauseOnBatteryPower = newValue } }
    }

    /// Pausing on any battery power already covers a low battery, so that rule steps aside.
    var showsLowBatteryRule: Bool { !pauseOnBatteryPower }
    var showsLowBatteryThreshold: Bool { showsLowBatteryRule && pauseOnLowBattery }

    // MARK: - Appearance

    public var theme: AppearanceMode {
        get { current.appearance.theme }
        set { preferences.update { $0.appearance.theme = newValue } }
    }

    public var menuBarIcon: MenuBarIconStyle {
        get { current.appearance.menuBarIcon }
        set { preferences.update { $0.appearance.menuBarIcon = newValue } }
    }

    public var menuBarCountdown: MenuBarCountdown {
        get { current.appearance.menuBarCountdown }
        set { preferences.update { $0.appearance.menuBarCountdown = newValue } }
    }

    var menuBarPreviewText: String? {
        switch menuBarCountdown {
        case .hidden: nil
        case .nextMovement: CountdownFormatter.string(for: .seconds(42))
        case .sessionRemaining: CountdownFormatter.string(for: .seconds(1_458))
        }
    }

    // MARK: - Shortcuts

    public var shortcut: GlobalShortcut? { current.shortcut }

    /// The saved shortcut couldn't be registered, usually because another app owns it.
    public var isShortcutUnavailable: Bool {
        !isRecordingShortcut && current.shortcut != nil && shortcuts.activeShortcut != current.shortcut
    }

    public var isDefaultShortcut: Bool { current.shortcut == .default }

    public func setShortcut(_ shortcut: GlobalShortcut?) {
        do {
            try shortcuts.register(shortcut)
            shortcutProblem = nil
            preferences.update { $0.shortcut = shortcut }
        } catch {
            shortcutProblem = switch error {
            case .alreadyInUse: .alreadyInUse
            case .failed: .registrationFailed
            }
            try? shortcuts.register(current.shortcut)
        }
    }

    /// While recording, the current global shortcut is released so pressing it is captured instead of
    /// triggering Nudge.
    public func shortcutRecordingDidChange(isRecording: Bool) {
        guard isRecording != isRecordingShortcut else { return }
        if isRecording {
            do {
                try shortcuts.register(nil)
                shortcutProblem = nil
                isRecordingShortcut = true
            } catch {
                shortcutProblem = .releaseFailed
            }
        } else {
            isRecordingShortcut = false
            if shortcuts.activeShortcut != current.shortcut {
                try? shortcuts.register(current.shortcut)
            }
        }
    }

    public var shortcutError: String? {
        switch shortcutProblem {
        case .alreadyInUse: .localized("That shortcut is already used by another app.")
        case .registrationFailed: .localized("macOS couldn’t register that shortcut.")
        case .releaseFailed: .localized("macOS couldn’t release the current shortcut.")
        case nil: nil
        }
    }

    public func restoreDefaultShortcut() {
        setShortcut(.default)
    }

    // MARK: - Helpers

    private func updateMovement(_ change: (inout MovementConfiguration) -> Void) {
        preferences.update { change(&$0.configuration.movement) }
    }
}
