/// What features report for usage statistics. Features depend on this, never on an analytics provider;
/// the composition root hands them the `UsageReporter`, which drops everything unless reporting is on.
@MainActor
public protocol UsageRecording: AnyObject {
    /// Call when the person actually sees a screen: when its window becomes visible or the screen changes
    /// while it's visible. Not on re-renders.
    func screenViewed(_ screen: AnalyticsScreen)
    /// For settings that aren't preferences, such as launch at login. Preferences are compared centrally.
    func settingChanged(_ setting: AnalyticsSetting, to value: AnalyticsValue)
}

/// Every screen Nudge reports, named as they appear in Firebase's screen reports.
public enum AnalyticsScreen: String, CaseIterable, Sendable {
    case panelSetup = "panel_setup"
    case panelSession = "panel_session"
    case panelCompleted = "panel_completed"
    case settingsGeneral = "settings_general"
    case settingsMovement = "settings_movement"
    case settingsPower = "settings_power"
    case settingsAppearance = "settings_appearance"
    case settingsShortcuts = "settings_shortcuts"
    case settingsAbout = "settings_about"
    case onboardingWelcome = "onboarding_welcome"
    case onboardingPermission = "onboarding_permission"
    case onboardingReady = "onboarding_ready"

    /// The window the screen lives in, for Firebase's `screen_class`.
    public var screenClass: String {
        switch self {
        case .panelSetup, .panelSession, .panelCompleted: "menu_bar_panel"
        case .settingsGeneral, .settingsMovement, .settingsPower, .settingsAppearance, .settingsShortcuts, .settingsAbout: "settings"
        case .onboardingWelcome, .onboardingPermission, .onboardingReady: "onboarding"
        }
    }
}

/// Every setting whose changes are reported, as `setting_changed` with this name.
public enum AnalyticsSetting: String, CaseIterable, Sendable {
    case mode
    case duration
    case interval
    case movementStyle = "movement_style"
    case distance
    case onlyWhenIdle = "only_when_idle"
    case idleThreshold = "idle_threshold"
    case keepMacAwake = "keep_mac_awake"
    case keepDisplayOn = "keep_display_on"
    case pauseWhenLocked = "pause_when_locked"
    case pauseOnLowBattery = "pause_on_low_battery"
    case lowBatteryThreshold = "low_battery_threshold"
    case pauseOnBatteryPower = "pause_on_battery_power"
    case notifyOnCompletion = "notify_on_completion"
    case rememberConfiguration = "remember_configuration"
    case theme
    case menuBarIcon = "menu_bar_icon"
    case menuBarCountdown = "menu_bar_countdown"
    case language
    case shortcut
    case launchAtLogin = "launch_at_login"

    /// The reportable value of every setting kept in preferences. Launch at login lives with macOS.
    static func values(of preferences: NudgePreferences) -> [AnalyticsSetting: AnalyticsValue] {
        let configuration = preferences.configuration
        let movement = configuration.movement
        let automation = preferences.automation
        let appearance = preferences.appearance
        return [
            .mode: .string(configuration.mode.rawValue),
            .duration: .string(configuration.duration.analyticsLabel),
            .interval: .string(movement.interval.analyticsLabel),
            .movementStyle: .string(movement.style.rawValue),
            .distance: .int(movement.distance.points),
            .onlyWhenIdle: .bool(movement.onlyWhenIdle),
            .idleThreshold: .int(movement.idleThreshold.seconds),
            .keepMacAwake: .bool(preferences.keepAwake.preventSystemSleep),
            .keepDisplayOn: .bool(preferences.keepAwake.preventDisplaySleep),
            .pauseWhenLocked: .bool(automation.pauseWhenScreenLocked),
            .pauseOnLowBattery: .bool(automation.pauseOnLowBattery),
            .lowBatteryThreshold: .int(automation.lowBatteryThreshold),
            .pauseOnBatteryPower: .bool(automation.pauseOnBatteryPower),
            .notifyOnCompletion: .bool(automation.notifyOnCompletion),
            .rememberConfiguration: .bool(preferences.rememberConfiguration),
            .theme: .string(appearance.theme.rawValue),
            .menuBarIcon: .string(appearance.menuBarIcon.rawValue),
            .menuBarCountdown: .string(appearance.menuBarCountdown.rawValue),
            .language: .string(preferences.language.rawValue),
            .shortcut: .string(preferences.shortcut.analyticsLabel),
        ]
    }
}
