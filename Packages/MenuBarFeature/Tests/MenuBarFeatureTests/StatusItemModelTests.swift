import Foundation
@testable import MenuBarFeature
import NudgeCore
import NudgeTestSupport
import Testing

@Suite("Status item")
@MainActor
struct StatusItemModelTests {
    private func makeModel(countdown: MenuBarCountdown = .hidden, icon: MenuBarIconStyle = .cursor) -> (TestEnvironment, StatusItemModel) {
        var preferences = NudgePreferences.default
        preferences.appearance.menuBarCountdown = countdown
        preferences.appearance.menuBarIcon = icon
        let env = TestEnvironment(preferences: preferences)
        return (env, StatusItemModel(engine: env.engine, preferences: env.preferences, clock: env.clock))
    }

    @Test func iconReflectsThePhase() async {
        let (env, model) = makeModel()
        #expect(model.renderedSymbolName == "cursorarrow")

        env.engine.start()
        await env.settle()
        #expect(model.renderedSymbolName == "cursorarrow.motionlines")

        env.engine.pause()
        await env.settle()
        #expect(model.renderedSymbolName == "pause.circle")
    }

    @Test func iconStyleFollowsPreferences() async {
        let (env, model) = makeModel()
        env.preferences.update { $0.appearance.menuBarIcon = .dot }
        await env.settle()
        #expect(model.renderedSymbolName == "circle")
    }

    @Test func noCountdownOrTickerByDefault() async {
        let (env, model) = makeModel()
        env.engine.start()
        await env.settle()
        #expect(model.renderedText == nil)
        #expect(!model.isTicking)
    }

    @Test func countdownShowsAndTicksWhileRunning() async {
        let (env, model) = makeModel(countdown: .nextMovement)
        env.engine.start()
        await env.settle()
        #expect(model.renderedText == "1:00")
        #expect(model.isTicking)

        env.clock.advance(by: .milliseconds(1_010))
        await env.settle()
        #expect(model.renderedText == "0:59")
    }

    @Test func tickerStopsWhenPaused() async {
        let (env, model) = makeModel(countdown: .nextMovement)
        env.engine.start()
        await env.settle()
        env.engine.pause()
        await env.settle()
        #expect(!model.isTicking)
        #expect(model.renderedText == nil)
    }

    @Test func sessionCountdownFallsBackToNextNudgeWithoutAnEnd() async {
        let (env, model) = makeModel(countdown: .sessionRemaining)
        env.engine.start()
        await env.settle()
        #expect(model.renderedText == "1:00")
    }

    @Test("Ticks land just after each whole second", arguments: [(42.3, 0.305), (42.0, 1.005)])
    func tickAlignment(remaining: Double, expected: Double) {
        let delay = StatusItemModel.timeUntilDisplayChanges(.seconds(remaining)).timeInterval
        #expect(abs(delay - expected) < 0.0001)
    }
}
