import AppKit
import NudgeCore

extension MovementStyle {
    public var title: String {
        switch self {
        case .subtle: "Subtle"
        case .circular: "Circle"
        case .horizontal: "Horizontal"
        case .vertical: "Vertical"
        }
    }

    public var symbolName: String {
        switch self {
        case .subtle: "smallcircle.filled.circle"
        case .circular: "circle.dashed"
        case .horizontal: "arrow.left.and.right"
        case .vertical: "arrow.up.and.down"
        }
    }
}

extension ActivityMode {
    public var shortTitle: String {
        switch self {
        case .moveCursor: "Move"
        case .keepAwake: "Awake"
        case .both: "Both"
        }
    }

    public var title: String {
        switch self {
        case .moveCursor: "Move cursor"
        case .keepAwake: "Keep awake"
        case .both: "Move & keep awake"
        }
    }
}

extension AppearanceMode {
    public var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    public var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

extension MenuBarCountdown {
    public var title: String {
        switch self {
        case .hidden: "Off"
        case .nextMovement: "Next nudge"
        case .sessionRemaining: "Session time"
        }
    }
}

extension PauseReason {
    public var title: String {
        switch self {
        case .accessibilityRevoked: "Accessibility access was turned off"
        case .screenLocked: "Screen locked"
        case .lowBattery: "Battery low"
        case .onBatteryPower: "On battery power"
        case .user: "Paused"
        }
    }
}

extension SessionFailure {
    public var message: String {
        switch self {
        case .cursorUnavailable: "Nudge couldn’t read or move the pointer."
        case .sleepPreventionUnavailable: "macOS didn’t allow Nudge to keep the Mac awake."
        }
    }
}

extension SessionPhase {
    public var title: String {
        switch self {
        case .ready: "Ready"
        case .running: "Running"
        case .waitingForIdle: "Waiting"
        case .paused: "Paused"
        case .permissionRequired: "Needs access"
        case .completed: "Done"
        case .failed: "Error"
        }
    }

    public var tone: StatusTone {
        switch self {
        case .ready: .neutral
        case .running, .completed: .active
        case .waitingForIdle: .calm
        case .paused, .permissionRequired: .caution
        case .failed: .critical
        }
    }
}

/// Theme management: applies the chosen appearance to every window Nudge owns.
@MainActor
public enum ThemeController {
    public static func apply(_ mode: AppearanceMode) {
        NSApplication.shared.appearance = mode.nsAppearance
    }
}
