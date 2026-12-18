import AppKit
import NudgeCore
@testable import NudgeDesignSystem
import Testing

@Suite("Countdown formatting")
struct CountdownFormatterTests {
    @Test("Formats minutes, seconds, and hours", arguments: [
        (0.0, "0:00"), (0.2, "0:01"), (42.0, "0:42"), (59.5, "1:00"), (60.0, "1:00"),
        (605.0, "10:05"), (3_600.0, "1:00:00"), (3_753.0, "1:02:33"),
    ])
    func formats(seconds: Double, expected: String) {
        #expect(CountdownFormatter.string(for: .seconds(seconds)) == expected)
    }

    @Test func negativeDurationsReadZero() {
        #expect(CountdownFormatter.string(for: .seconds(-3)) == "0:00")
    }
}

@Suite("Value labels")
struct ValueLabelTests {
    @Test("Interval segment labels are compact", arguments: [
        (5, "5s"), (15, "15s"), (60, "1m"), (90, "1m 30s"), (300, "5m"), (3_600, "1h"),
    ])
    func intervalLabels(seconds: Int, expected: String) {
        #expect(MovementInterval.clamped(seconds: seconds).shortLabel == expected)
    }

    @Test("Every-labels stay short enough for one line", arguments: [
        (15, "Every 15 seconds"), (60, "Every minute"), (300, "Every 5 minutes"), (75, "Every 1m 15s"), (3_600, "Every hour"),
    ])
    func everyLabels(seconds: Int, expected: String) {
        #expect(MovementInterval.clamped(seconds: seconds).everyLabel == expected)
    }

    @Test func indefiniteSessionsReadUntilStopped() {
        #expect(SessionDuration.indefinite.label == "Until stopped")
    }
}

@Suite("Symbols")
@MainActor
struct SymbolTests {
    private let phases: [SessionPhase] = [
        .ready, .running, .waitingForIdle, .paused(.user), .permissionRequired, .completed, .failed(.cursorUnavailable),
    ]

    @Test("Every menu bar glyph resolves", arguments: MenuBarIconStyle.allCases)
    func menuBarGlyphsResolve(style: MenuBarIconStyle) {
        for phase in phases {
            for mode in ActivityMode.allCases {
                let name = style.symbolName(for: phase, mode: mode)
                #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "Missing symbol \(name)")
            }
        }
    }

    @Test func movementStyleSymbolsResolve() {
        for style in MovementStyle.allCases {
            #expect(NSImage(systemSymbolName: style.symbolName, accessibilityDescription: nil) != nil)
        }
    }

    @Test func keepAwakeSessionsShowACupInsteadOfMotion() {
        #expect(MenuBarIconStyle.cursor.symbolName(for: .running, mode: .keepAwake) == "cup.and.saucer.fill")
        #expect(MenuBarIconStyle.cursor.symbolName(for: .running, mode: .both) == "cursorarrow.motionlines")
    }

    @Test func phaseTonesMatchTheirMeaning() {
        #expect(SessionPhase.running.tone == .active)
        #expect(SessionPhase.waitingForIdle.tone == .calm)
        #expect(SessionPhase.paused(.screenLocked).tone == .caution)
        #expect(SessionPhase.failed(.cursorUnavailable).tone == .critical)
        #expect(SessionPhase.ready.tone == .neutral)
    }
}
