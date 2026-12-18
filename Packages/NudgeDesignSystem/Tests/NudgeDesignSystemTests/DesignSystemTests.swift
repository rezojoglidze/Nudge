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

@Suite("Orbit presentation")
struct OrbitPresentationTests {
    @Test("Chosen intervals read naturally", arguments: [
        (5, "5 sec"), (45, "45 sec"), (60, "1 min"), (75, "1 min 15 sec"), (300, "5 min"), (3_600, "1 hr"),
    ])
    func intervalValues(seconds: Int, expected: String) {
        #expect(MovementInterval.clamped(seconds: seconds).valueLabel == expected)
    }

    @Test func subtleAlwaysTravelsOnePoint() {
        let distance = MovementDistance.clamped(points: 32)
        #expect(MovementStyle.subtle.distanceLabel(distance) == "1 pt")
        #expect(MovementStyle.circular.distanceLabel(distance) == "32 pt")
    }

    @Test func shortcutsSplitIntoKeysAndReadAsWords() {
        #expect(ShortcutText.keys("⌃⌥⌘N") == ["⌃", "⌥", "⌘", "N"])
        #expect(ShortcutText.keys("F5") == ["F5"])
        #expect(ShortcutText.spoken("⌃⌥⌘N") == "Control Option Command N")
        #expect(ShortcutText.spoken("⇧⌘Space") == "Shift Command Space")
    }

    @Test func onlyFailedPointerTestsHaveAMessage() {
        #expect(PreviewResult.moved.failureMessage == nil)
        for result in [PreviewResult.permissionRequired, .interrupted, .unavailable, .busy] {
            #expect(result.failureMessage != nil)
        }
    }

    @Test func everyModeHasAnEffectAndASymbol() {
        for mode in ActivityMode.allCases {
            #expect(!mode.effect.isEmpty)
            #expect(NSImage(systemSymbolName: mode.symbolName, accessibilityDescription: nil) != nil, "Missing symbol \(mode.symbolName)")
        }
    }
}

@Suite("Orbit alignment")
@MainActor
struct OrbitAlignmentTests {
    @Test func brandFramesExcludeCanvasMargins() {
        #expect(Metrics.brandArtworkSide(for: Metrics.headerIconSize) == 34)
        #expect(Metrics.brandArtworkSide(for: Metrics.sidebarIconSize) == Metrics.sidebarItemHeight)
    }

    @Test func glyphsFitAndStayCentered() {
        let side = Metrics.menuBarGlyphSize
        for size in [CGSize(width: 10, height: 15), CGSize(width: 18, height: 18), CGSize(width: 24, height: 16)] {
            let rect = MenuBarIconRenderer.glyphRect(for: size, height: side)
            #expect(rect.midX == side / 2)
            #expect(rect.midY == side / 2)
            #expect(rect.width <= side && rect.height <= side)
            #expect(rect.width * size.height == rect.height * size.width)
        }
    }

    @Test func statusChangesKeepTheSameIconSlot() {
        let side = Metrics.menuBarGlyphSize
        let ready = MenuBarIconRenderer.image(symbolName: "cursorarrow", text: "1:42")
        for style in MenuBarIconStyle.allCases {
            for phase in [SessionPhase.ready, .running, .waitingForIdle, .paused(.user), .permissionRequired, .completed] {
                let name = style.symbolName(for: phase, mode: .moveCursor)
                let bare = MenuBarIconRenderer.image(symbolName: name, text: nil)
                let timed = MenuBarIconRenderer.image(symbolName: name, text: "1:42")
                #expect(bare.size == CGSize(width: side, height: side))
                #expect(timed.size == ready.size)
                #expect(bare.isTemplate && timed.isTemplate)
            }
        }
    }

    @Test func contoursAndPointerShareACenter() {
        let panelWidth = Metrics.popoverWidth - 2 * Metrics.panelInset
        let paneWidth = Metrics.settingsWindow.width - Metrics.sidebarWidth - Metrics.hairline
            - 2 * (Metrics.settingsContentInset - Spacing.xxSmall)
        for width in [panelWidth, paneWidth] {
            let lines = CGSize(width: width * Metrics.orbitLinesShare, height: Metrics.orbitHeight)
            let center = OrbitContours.center(in: lines)
            let offsetFromRight = lines.width - center.x
            #expect(abs(offsetFromRight - width * Metrics.orbitTraceShare / 2) < 0.001)
            #expect(center.y == lines.height / 2)
        }
    }
}

@Suite("Orbit path geometry")
struct OrbitPathGeometryTests {
    @Test("Every demonstration ends where it rests", arguments: MovementStyle.allCases)
    func demonstrationsEndAtRest(style: MovementStyle) {
        let rest = OrbitPathGeometry.restingPoint(style)
        #expect(abs(OrbitPathGeometry.position(style: style, progress: 1) - rest) < 0.0001)
        #expect(abs(OrbitPathGeometry.position(style: style, progress: 0) - rest) < 0.0001)
    }

    @Test func linesTravelOutAndBackWithinThePath() {
        for style in [MovementStyle.horizontal, .vertical] {
            let positions = stride(from: 0.0, through: 1.0, by: 0.05).map { OrbitPathGeometry.position(style: style, progress: $0) }
            #expect(positions.allSatisfy { (0...1).contains($0) })
            let midway = OrbitPathGeometry.position(style: style, progress: 0.5)
            #expect(abs(midway - (OrbitPathGeometry.restingPoint(style) - OrbitPathGeometry.sweep)) < 0.0001)
        }
    }

    @Test func distanceScalesTheIllustration() {
        let near = OrbitPathGeometry.path(style: .circular, distance: 1).boundingRect
        let far = OrbitPathGeometry.path(style: .circular, distance: 64).boundingRect
        #expect(far.width > near.width * 2)
        #expect(far.height <= OrbitPathGeometry.canvasHeight)
        #expect(OrbitPathGeometry.path(style: .horizontal, distance: 64).boundingRect.width <= OrbitPathGeometry.canvasWidth)
    }

    @Test func aLoopTrailWrapsAcrossItsStart() {
        let path = OrbitPathGeometry.path(style: .circular, distance: 32)
        #expect(OrbitPathGeometry.trail(of: path, style: .circular, at: 0.1).count == 2)
        #expect(OrbitPathGeometry.trail(of: path, style: .circular, at: 0.6).count == 1)
        let line = OrbitPathGeometry.path(style: .vertical, distance: 32)
        #expect(OrbitPathGeometry.trail(of: line, style: .vertical, at: 0.1).count == 1)
    }
}
