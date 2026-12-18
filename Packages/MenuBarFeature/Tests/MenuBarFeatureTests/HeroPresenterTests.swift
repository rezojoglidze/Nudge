import Foundation
@testable import MenuBarFeature
import NudgeCore
import NudgeDesignSystem
import Testing

@Suite("Hero presentation")
struct HeroPresenterTests {
    private let configuration = SessionConfiguration.default

    private func timing(
        untilNext: Duration? = nil,
        interval: Duration? = nil,
        remaining: Duration? = nil,
        length: Duration? = nil,
        active: Duration = .zero
    ) -> SessionTiming {
        SessionTiming(
            activeTime: active,
            untilNextMovement: untilNext,
            movementInterval: interval,
            sessionRemaining: remaining,
            sessionLength: length,
            sessionEndDate: nil
        )
    }

    private func present(_ phase: SessionPhase, timing: SessionTiming? = nil, configuration: SessionConfiguration? = nil, summary: SessionSummary? = nil) -> HeroPresentation {
        HeroPresenter.presentation(for: .init(
            phase: phase,
            configuration: configuration ?? self.configuration,
            session: nil,
            timing: timing,
            summary: summary
        ))
    }

    @Test func readyPreviewsTheIntervalWithAnEmptyRing() {
        let hero = present(.ready)
        #expect(hero.value == .countdown("1:00"))
        #expect(hero.detail == "Every minute · Until stopped")
        #expect(hero.tone == .neutral)
        #expect(hero.progress == 0)
    }

    @Test func runningCountsDownToTheNextNudge() {
        let hero = present(.running, timing: timing(untilNext: .seconds(15), interval: .seconds(60)))
        #expect(hero.caption == "Next nudge")
        #expect(hero.value == .countdown("0:15"))
        #expect(hero.progress == 0.25)
        #expect(hero.tone == .active)
        #expect(hero.accessibilityLabel.contains("15 seconds"))
    }

    @Test func boundedKeepAwakeShowsTimeLeft() {
        var keepAwake = configuration
        keepAwake.mode = .keepAwake
        let hero = present(.running, timing: timing(remaining: .seconds(450), length: .seconds(900)), configuration: keepAwake)
        #expect(hero.caption == "Time left")
        #expect(hero.value == .countdown("7:30"))
        #expect(hero.progress == 0.5)
    }

    @Test func unboundedKeepAwakeShowsElapsedTime() {
        var keepAwake = configuration
        keepAwake.mode = .keepAwake
        let hero = present(.running, timing: timing(active: .seconds(754)), configuration: keepAwake)
        #expect(hero.caption == "Awake for")
        #expect(hero.value == .countdown("12:34"))
    }

    @Test func waitingExplainsWhenNudgingResumes() {
        let hero = present(.waitingForIdle)
        #expect(hero.tone == .calm)
        #expect(hero.detail.contains("1 min"))
    }

    @Test func automaticPausesExplainTheirReason() {
        let hero = present(.paused(.lowBattery), timing: timing(untilNext: .seconds(30), interval: .seconds(60)))
        #expect(hero.detail == PauseReason.lowBattery.title)
        #expect(hero.value == .countdown("0:30"))
        #expect(hero.tone == .caution)
    }

    @Test func completionSummarizesTheSession() {
        let date = Date(timeIntervalSinceReferenceDate: 0)
        let summary = SessionSummary(mode: .both, startDate: date, endDate: date, activeDuration: .seconds(3_600), movementCount: 1)
        let hero = present(.completed, summary: summary)
        #expect(hero.detail.contains("1 nudge"))
    }

    @Test func completionWithoutNudgesOmitsTheCount() {
        let date = Date(timeIntervalSinceReferenceDate: 0)
        let summary = SessionSummary(mode: .both, startDate: date, endDate: date, activeDuration: .seconds(60), movementCount: 0)
        #expect(!present(.completed, summary: summary).detail.contains("nudge"))
    }

    @Test func failuresShowTheirMessage() {
        let hero = present(.failed(.sleepPreventionUnavailable))
        #expect(hero.detail == SessionFailure.sleepPreventionUnavailable.message)
        #expect(hero.tone == .critical)
    }
}
