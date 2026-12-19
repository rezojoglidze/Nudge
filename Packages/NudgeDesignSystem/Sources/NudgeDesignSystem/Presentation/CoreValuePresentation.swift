import AppKit
import NudgeCore

extension MovementStyle {
    public var title: String {
        switch self {
        case .subtle: .localized("Subtle")
        case .circular: .localized("Circle")
        case .horizontal: .localized("Horizontal")
        case .vertical: .localized("Vertical")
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
        case .subtle: .localized("Subtle: move one point diagonally and back.")
        case .circular: .localized("Circle: follow a loop back to the starting point.")
        case .horizontal: .localized("Horizontal: move sideways and back.")
        case .vertical: .localized("Vertical: move up or down and back.")
        }
    }

    /// The distance a style actually travels. Subtle always moves a single point.
    public func distanceLabel(_ distance: MovementDistance) -> String {
        (usesDistance ? distance : .clamped(points: 1)).label
    }
}

extension ActivityMode {
    public var shortTitle: String {
        switch self {
        case .moveCursor: .localized("Move")
        case .keepAwake: .localized("Awake")
        case .both: .localized("Both")
        }
    }

    public var title: String {
        switch self {
        case .moveCursor: .localized("Move pointer")
        case .keepAwake: .localized("Keep awake")
        case .both: .localized("Move & keep awake")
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
        case .moveCursor: .localized("Moves the pointer only. Your Mac sleeps as usual.")
        case .keepAwake: .localized("Keeps your Mac awake. The pointer stays still.")
        case .both: .localized("Moves the pointer and keeps your Mac awake.")
        }
    }
}

extension AppearanceMode {
    public var title: String {
        switch self {
        case .system: .localized("System")
        case .light: .localized("Light")
        case .dark: .localized("Dark")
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
        case .hidden: .localized("Off")
        case .nextMovement: .localized("Next nudge")
        case .sessionRemaining: .localized("Session time")
        }
    }
}

extension PauseReason {
    public var title: String {
        switch self {
        case .accessibilityRevoked: .localized("Accessibility access was turned off")
        case .screenLocked: .localized("Screen locked")
        case .lowBattery: .localized("Battery low")
        case .onBatteryPower: .localized("On battery power")
        case .user: .localized("Paused")
        }
    }
}

extension SessionFailure {
    public var message: String {
        switch self {
        case .cursorUnavailable: .localized("Nudge couldn’t read or move the pointer.")
        case .sleepPreventionUnavailable: .localized("macOS didn’t allow Nudge to keep the Mac awake.")
        }
    }
}

extension PreviewResult {
    /// Why a pointer test didn't finish, or `nil` when it did.
    public var failureMessage: String? {
        switch self {
        case .moved: nil
        case .permissionRequired: .localized("Allow Accessibility access in System Settings, then test again.")
        case .interrupted: .localized("The test stopped because you moved the pointer. Try again.")
        case .unavailable: .localized("Nudge couldn’t move your pointer. Check Accessibility access and try again.")
        case .busy: .localized("A movement is in progress. Try again in a moment.")
        }
    }
}

extension SessionPhase {
    public var title: String {
        switch self {
        case .ready: .localized("Ready")
        case .running: .localized("Running")
        case .waitingForIdle: .localized("Waiting")
        case .paused: .localized("Paused")
        case .permissionRequired: .localized("Needs access")
        case .completed: .localized("Done")
        case .failed: .localized("Error")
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
