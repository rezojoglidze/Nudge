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
            case .general: "General"
            case .movement: "Movement"
            case .power: "Power"
            case .appearance: "Appearance"
            case .shortcuts: "Shortcuts"
            case .about: "About"
            }
        }

        public var symbolName: String {
            switch self {
            case .general: "gearshape"
            case .movement: "cursorarrow.motionlines"
            case .power: "bolt"
            case .appearance: "paintbrush"
            case .shortcuts: "keyboard"
            case .about: "info.circle"
            }
        }
    }

    public enum IntervalChoice: Hashable, Sendable {
        case preset(MovementInterval)
        case custom
    }

    public var selectedPane: Pane = .general
    public let appInfo: AppInfo

    public private(set) var launchAtLoginStatus: LaunchAtLoginStatus
    public private(set) var launchAtLoginError: String?
    public private(set) var intervalError: String?
    public private(set) var shortcutError: String?
    public private(set) var isAccessibilityTrusted: Bool
    private var prefersCustomInterval: Bool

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
        appInfo: AppInfo
    ) {
        self.preferences = preferences
        self.engine = engine
        self.launchAtLogin = launchAtLogin
        self.shortcuts = shortcuts
        self.permissions = permissions
        self.notifier = notifier
        self.appInfo = appInfo
        launchAtLoginStatus = launchAtLogin.status
        isAccessibilityTrusted = permissions.isTrusted
        prefersCustomInterval = !preferences.configuration.movement.interval.isPreset
    }

    private var current: NudgePreferences { preferences.preferences }

    /// Re-reads state owned by macOS, which can change while Settings is closed.
    public func refresh() {
        launchAtLoginStatus = launchAtLogin.status
        isAccessibilityTrusted = permissions.isTrusted
    }

    // MARK: - General

    public var launchesAtLogin: Bool {
        get { launchAtLoginStatus != .disabled }
        set {
            do {
                try launchAtLogin.setEnabled(newValue)
                launchAtLoginError = nil
            } catch {
                launchAtLoginError = "macOS couldn’t update the login item. Try again from System Settings."
            }
            launchAtLoginStatus = launchAtLogin.status
        }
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
            return prefersCustomInterval || !interval.isPreset ? .custom : .preset(interval)
        }
        set {
            switch newValue {
            case .preset(let interval):
                prefersCustomInterval = false
                intervalError = nil
                updateMovement { $0.interval = interval }
            case .custom:
                prefersCustomInterval = true
            }
        }
    }

    public func title(for choice: IntervalChoice) -> String {
        switch choice {
        case .preset(let interval): DurationText.spoken(interval.duration)
        case .custom: "Custom"
        }
    }

    /// Seconds for the custom interval field. Out-of-range values are rejected with an explanation.
    public var customIntervalSeconds: Int {
        get { current.configuration.movement.interval.seconds }
        set {
            do {
                let interval = try MovementInterval(seconds: newValue)
                intervalError = nil
                updateMovement { $0.interval = interval }
            } catch {
                intervalError = error.errorDescription
            }
        }
    }

    public var style: MovementStyle {
        get { current.configuration.movement.style }
        set { updateMovement { $0.style = newValue } }
    }

    public var distance: Double {
        get { Double(current.configuration.movement.distance.points) }
        set { updateMovement { $0.distance = .clamped(points: Int(newValue.rounded())) } }
    }

    public var distanceRange: ClosedRange<Double> {
        Double(MovementDistance.range.lowerBound)...Double(MovementDistance.range.upperBound)
    }

    public var distanceLabel: String { "\(current.configuration.movement.distance.points) pt" }
    public var distanceEnabled: Bool { style.usesDistance }
    public var isPreviewing: Bool { engine.isMoving }

    public func previewMovement() async {
        if await engine.previewMovement() == .permissionRequired {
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
        get { current.configuration.mode }
        set { preferences.update { $0.configuration.mode = newValue } }
    }

    /// The mode can't change under a running session; it applies to the next one.
    public var isSessionActive: Bool { engine.activeSession != nil }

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

    public var lowBatteryThresholdOptions: [Int] { AutomationPreferences.lowBatteryThresholdOptions }

    public var pauseOnBatteryPower: Bool {
        get { current.automation.pauseOnBatteryPower }
        set { preferences.update { $0.automation.pauseOnBatteryPower = newValue } }
    }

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

    // MARK: - Shortcuts

    public var shortcut: GlobalShortcut? { current.shortcut }

    /// The saved shortcut couldn't be registered, usually because another app owns it.
    public var isShortcutUnavailable: Bool {
        current.shortcut != nil && shortcuts.activeShortcut != current.shortcut
    }

    public var isDefaultShortcut: Bool { current.shortcut == .default }

    public func setShortcut(_ shortcut: GlobalShortcut?) {
        do {
            try shortcuts.register(shortcut)
            shortcutError = nil
            preferences.update { $0.shortcut = shortcut }
        } catch {
            shortcutError = switch error {
            case .alreadyInUse: "That shortcut is already used by another app."
            case .failed: "macOS couldn’t register that shortcut."
            }
            try? shortcuts.register(current.shortcut)
        }
    }

    /// While recording, the current global shortcut is released so pressing it is captured instead of
    /// triggering Nudge.
    public func shortcutRecordingDidChange(isRecording: Bool) {
        if isRecording {
            try? shortcuts.register(nil)
        } else if shortcuts.activeShortcut != current.shortcut {
            try? shortcuts.register(current.shortcut)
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
