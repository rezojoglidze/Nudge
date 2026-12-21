import Foundation

public enum AnalyticsValue: Equatable, Sendable, CustomStringConvertible {
    case string(String)
    case int(Int)
    case bool(Bool)

    public var description: String {
        switch self {
        case .string(let value): value
        case .int(let value): String(value)
        case .bool(let value): String(value)
        }
    }
}

/// One usage event. Events are only built by the factories below, from enums, flags and rounded numbers,
/// so nothing free-form (typed text, names, paths, positions) can reach a property.
public struct AnalyticsEvent: Equatable, Sendable {
    public let name: String
    public let properties: [String: AnalyticsValue]

    init(name: String, properties: [String: AnalyticsValue] = [:]) {
        self.name = name
        self.properties = properties
    }

    func adding(_ context: [String: AnalyticsValue]) -> AnalyticsEvent {
        AnalyticsEvent(name: name, properties: context.merging(properties) { _, own in own })
    }
}

extension AnalyticsEvent {
    static func onboardingCompleted(accessibilityGranted: Bool, finishedAllSteps: Bool) -> AnalyticsEvent {
        AnalyticsEvent(name: "onboarding_completed", properties: [
            "accessibility_granted": .bool(accessibilityGranted),
            "finished_all_steps": .bool(finishedAllSteps),
        ])
    }

    static func sessionStarted(
        _ configuration: SessionConfiguration,
        keepAwake: KeepAwakeOptions,
        at date: Date,
        calendar: Calendar
    ) -> AnalyticsEvent {
        var properties: [String: AnalyticsValue] = [
            "mode": .string(configuration.mode.rawValue),
            "duration": .string(configuration.duration.analyticsLabel),
            "local_hour": .int(calendar.component(.hour, from: date)),
            "local_weekday": .int(calendar.component(.weekday, from: date)),
        ]
        if configuration.mode.movesCursor {
            let movement = configuration.movement
            properties["interval"] = .string(movement.interval.analyticsLabel)
            properties["style"] = .string(movement.style.rawValue)
            properties["only_when_idle"] = .bool(movement.onlyWhenIdle)
        }
        if configuration.mode.keepsAwake {
            properties["keeps_display_on"] = .bool(keepAwake.preventDisplaySleep)
        }
        return AnalyticsEvent(name: "session_started", properties: properties)
    }

    static func sessionEnded(_ summary: SessionSummary, reason: SessionEndReason) -> AnalyticsEvent {
        var properties: [String: AnalyticsValue] = [
            "end_reason": .string(reason.analyticsLabel),
            "mode": .string(summary.mode.rawValue),
            "active_minutes": .int(Int((summary.activeDuration.timeInterval / 60).rounded())),
        ]
        if summary.mode.movesCursor {
            properties["nudge_count"] = .int(summary.movementCount)
        }
        if case .failed(let failure) = reason {
            properties["failure"] = .string(failure.analyticsLabel)
        }
        return AnalyticsEvent(name: "session_ended", properties: properties)
    }

    /// A session was running when Nudge last stopped without quitting: a crash, a force quit or power loss.
    static let sessionInterrupted = AnalyticsEvent(name: "session_ended", properties: ["end_reason": .string("interrupted")])

    static let activeDay = AnalyticsEvent(name: "active_day")

    static func accessNeeded(duringSession: Bool) -> AnalyticsEvent {
        AnalyticsEvent(name: "permission_blocked", properties: [
            "context": .string(duringSession ? "revoked_during_session" : "start"),
        ])
    }

    static func settingsSnapshot(_ preferences: NudgePreferences, launchesAtLogin: Bool) -> AnalyticsEvent {
        AnalyticsEvent(name: "settings_snapshot", properties: [
            "language": .string(preferences.language.rawValue),
            "theme": .string(preferences.appearance.theme.rawValue),
            "menu_bar_icon": .string(preferences.appearance.menuBarIcon.rawValue),
            "menu_bar_countdown": .string(preferences.appearance.menuBarCountdown.rawValue),
            "launches_at_login": .bool(launchesAtLogin),
            "notifies_on_completion": .bool(preferences.automation.notifyOnCompletion),
            "remembers_configuration": .bool(preferences.rememberConfiguration),
            "shortcut": .string(preferences.shortcut.analyticsLabel),
            "pause_when_locked": .bool(preferences.automation.pauseWhenScreenLocked),
            "pause_on_low_battery": .bool(preferences.automation.pauseOnLowBattery),
            "pause_on_battery_power": .bool(preferences.automation.pauseOnBatteryPower),
        ])
    }
}

extension AnalyticsEvent {
    /// Firebase's own screen event, logged by hand because macOS has no automatic screen reporting.
    static func screenView(_ screen: AnalyticsScreen) -> AnalyticsEvent {
        AnalyticsEvent(name: "screen_view", properties: [
            "screen_name": .string(screen.rawValue),
            "screen_class": .string(screen.screenClass),
        ])
    }

    static func sessionPaused(_ reason: PauseReason) -> AnalyticsEvent {
        AnalyticsEvent(name: "session_paused", properties: ["reason": .string(reason.analyticsLabel)])
    }

    /// `after` names what the session was paused for, which tells a manual resume from an automatic one.
    static func sessionResumed(after reason: PauseReason) -> AnalyticsEvent {
        AnalyticsEvent(name: "session_resumed", properties: ["after": .string(reason.analyticsLabel)])
    }

    static func settingChanged(_ setting: AnalyticsSetting, to value: AnalyticsValue) -> AnalyticsEvent {
        AnalyticsEvent(name: "setting_changed", properties: [
            "setting": .string(setting.rawValue),
            "value": .string(value.description),
        ])
    }
}

extension Optional where Wrapped == GlobalShortcut {
    var analyticsLabel: String {
        switch self {
        case nil: "none"
        case .some(GlobalShortcut.default): "default"
        default: "custom"
        }
    }
}

extension PauseReason {
    var analyticsLabel: String {
        switch self {
        case .accessibilityRevoked: "accessibility_revoked"
        case .screenLocked: "screen_locked"
        case .lowBattery: "low_battery"
        case .onBatteryPower: "on_battery_power"
        case .user: "user"
        }
    }
}

extension SessionDuration {
    /// Presets by name; any custom length is just "custom", so exact values never identify anyone.
    var analyticsLabel: String {
        switch self {
        case .indefinite: "indefinite"
        case .until: "until_time"
        case .length(let length): length.isPreset ? "\(length.minutes)m" : "custom"
        }
    }
}

extension MovementInterval {
    var analyticsLabel: String { isPreset ? "\(seconds)s" : "custom" }
}

private extension SessionEndReason {
    var analyticsLabel: String {
        switch self {
        case .completed: "completed"
        case .stopped: "stopped"
        case .failed: "failed"
        case .appQuit: "app_quit"
        }
    }
}

private extension SessionFailure {
    var analyticsLabel: String {
        switch self {
        case .cursorUnavailable: "cursor_unavailable"
        case .sleepPreventionUnavailable: "sleep_prevention_unavailable"
        }
    }
}
