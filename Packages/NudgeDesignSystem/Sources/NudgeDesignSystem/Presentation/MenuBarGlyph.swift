import NudgeCore

extension MenuBarIconStyle {
    public var title: String {
        switch self {
        case .cursor: .localized("Cursor")
        case .mouse: .localized("Mouse")
        case .dot: .localized("Dot")
        }
    }

    /// The glyph shown while a session runs, used to preview the style.
    public var previewSymbolName: String {
        symbolName(for: .running, mode: .moveCursor)
    }

    /// The SF Symbol for the menu bar in a given state. Every symbol exists on macOS 14.
    public func symbolName(for phase: SessionPhase, mode: ActivityMode?) -> String {
        switch phase {
        case .ready: readySymbol
        case .running: mode == .keepAwake ? keepAwakeSymbol : runningSymbol
        case .waitingForIdle: waitingSymbol
        case .paused: "pause.circle"
        case .permissionRequired: self == .cursor ? "cursorarrow.slash" : "exclamationmark.triangle"
        case .completed: "checkmark.circle"
        case .failed: "exclamationmark.triangle"
        }
    }

    private var readySymbol: String {
        switch self {
        case .cursor: "cursorarrow"
        case .mouse: "computermouse"
        case .dot: "circle"
        }
    }

    private var runningSymbol: String {
        switch self {
        case .cursor: "cursorarrow.motionlines"
        case .mouse: "computermouse.fill"
        case .dot: "circle.fill"
        }
    }

    private var keepAwakeSymbol: String {
        self == .dot ? "circle.fill" : "cup.and.saucer.fill"
    }

    private var waitingSymbol: String {
        switch self {
        case .cursor: "cursorarrow.click.badge.clock"
        case .mouse: "hourglass"
        case .dot: "circle.dotted"
        }
    }
}
