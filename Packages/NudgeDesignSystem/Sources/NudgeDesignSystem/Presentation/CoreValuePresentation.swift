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

    public var previewDescription: String {
        switch self {
        case .subtle: "Subtle: move one point diagonally and back."
        case .circular: "Circle: follow a loop back to the starting point."
        case .horizontal: "Horizontal: move sideways and back."
        case .vertical: "Vertical: move up or down and back."
        }
    }

    /// The distance a style actually travels. Subtle always moves a single point.
    public func distanceLabel(_ distance: MovementDistance) -> String {
        usesDistance ? "\(distance.points) pt" : "1 pt"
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
        case .moveCursor: "Move pointer"
        case .keepAwake: "Keep awake"
        case .both: "Move & keep awake"
        }
    }

    public var symbolName: String {
        switch self {
        case .moveCursor: "cursorarrow"
        case .keepAwake: "cup.and.saucer"
        case .both: "square.2.layers.3d"
        }
    }

    /// What the mode does to the Mac, in one sentence.
    public var effect: String {
        switch self {
        case .moveCursor: "Moves the pointer only. Your Mac sleeps as usual."
        case .keepAwake: "Keeps your Mac awake. The pointer stays still."
        case .both: "Moves the pointer and keeps your Mac awake."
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

extension PreviewResult {
    /// Why a pointer test didn't finish, or `nil` when it did.
    public var failureMessage: String? {
        switch self {
        case .moved: nil
        case .permissionRequired: "Allow Accessibility access in System Settings, then test again."
        case .interrupted: "The test stopped because you moved the pointer. Try again."
        case .unavailable: "Nudge couldn’t move your pointer. Check Accessibility access and try again."
        case .busy: "A movement is in progress. Try again in a moment."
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

/// Splits and speaks shortcut strings such as "⌃⌥⌘N".
public enum ShortcutText {
    private static let modifierNames: [Character: String] = ["⌃": "Control", "⌥": "Option", "⇧": "Shift", "⌘": "Command"]

    /// One entry per key: each modifier symbol, then the key itself.
    public static func keys(_ text: String) -> [String] {
        let modifiers = text.prefix { modifierNames[$0] != nil }
        let key = String(text.dropFirst(modifiers.count))
        return modifiers.map(String.init) + (key.isEmpty ? [] : [key])
    }

    /// "Control Option Command N", so VoiceOver doesn't read symbol names.
    public static func spoken(_ text: String) -> String {
        keys(text).map { key in key.count == 1 ? modifierNames[Character(key)] ?? key : key }.joined(separator: " ")
    }
}

/// Theme management: applies the chosen appearance to every window Nudge owns.
@MainActor
public enum ThemeController {
    public static func apply(_ mode: AppearanceMode) {
        NSApplication.shared.appearance = mode.nsAppearance
    }
}
