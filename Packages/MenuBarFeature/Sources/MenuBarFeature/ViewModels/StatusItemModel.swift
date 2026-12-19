import AppKit
import NudgeCore
import NudgeDesignSystem
import Observation

/// Drives the menu bar icon. Re-renders when the session or appearance changes, and ticks once a second
/// only while a countdown is visible in the menu bar.
@MainActor
@Observable
public final class StatusItemModel {
    private struct Rendering: Equatable {
        let symbolName: String
        let text: String?
        let accessibilityLabel: String
    }

    public private(set) var image = NSImage()
    public private(set) var accessibilityLabel = "Nudge"

    private let engine: SessionEngine
    private let preferences: PreferencesController
    private let clock: any SessionClock
    @ObservationIgnored private var rendering: Rendering?
    @ObservationIgnored private var tickerTask: Task<Void, Never>?

    public init(engine: SessionEngine, preferences: PreferencesController, clock: any SessionClock) {
        self.engine = engine
        self.preferences = preferences
        self.clock = clock
        refresh()
        observeChanges()
    }

    var renderedSymbolName: String? { rendering?.symbolName }
    var renderedText: String? { rendering?.text }
    var isTicking: Bool { tickerTask != nil }

    /// The duration shown next to the icon, if the user asked for one and it's meaningful now.
    var displayedDuration: Duration? {
        guard engine.phase == .running, let timing = engine.timing() else { return nil }
        switch preferences.preferences.appearance.menuBarCountdown {
        case .hidden: return nil
        case .nextMovement: return MenuBarViewModel.displayedDeadline(timing)
        case .sessionRemaining: return timing.sessionRemaining ?? timing.untilNextMovement
        }
    }

    private func observeChanges() {
        withObservationTracking {
            _ = engine.machine
            _ = preferences.preferences.appearance
            _ = Localization.language
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.refresh()
                self?.observeChanges()
            }
        }
    }

    private func refresh() {
        render()
        restartTicker()
    }

    private func render() {
        let style = preferences.preferences.appearance.menuBarIcon
        let mode = engine.activeSession?.mode ?? preferences.configuration.mode
        let phase = engine.phase
        let text = displayedDuration.map(CountdownFormatter.string)
        let next = Rendering(
            symbolName: style.symbolName(for: phase, mode: mode),
            text: text,
            accessibilityLabel: ["Nudge", phase.title, text].compactMap { $0 }.joined(separator: ", ")
        )
        guard next != rendering else { return }
        if next.symbolName != rendering?.symbolName || next.text != rendering?.text {
            image = MenuBarIconRenderer.image(symbolName: next.symbolName, text: next.text)
        }
        rendering = next
        accessibilityLabel = next.accessibilityLabel
    }

    private func restartTicker() {
        tickerTask?.cancel()
        tickerTask = nil
        guard displayedDuration != nil else { return }
        let clock = clock
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let remaining = self?.displayedDuration else { return }
                let untilNextChange = Self.timeUntilDisplayChanges(remaining)
                do {
                    try await clock.sleep(until: clock.now + untilNextChange)
                } catch {
                    return
                }
                self?.render()
            }
        }
    }

    /// A rounded-up countdown changes when the remaining time crosses a whole second.
    static func timeUntilDisplayChanges(_ remaining: Duration) -> Duration {
        let seconds = remaining.timeInterval
        let fraction = seconds - seconds.rounded(.down)
        return Duration(timeInterval: (fraction > 0 ? fraction : 1) + 0.005)
    }
}
