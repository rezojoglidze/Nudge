import Foundation
@testable import MenuBarFeature
import NudgeCore
import NudgeDesignSystem
import Testing

@Suite("Live session presentation")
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

    private func present(_ phase: SessionPhase, timing: SessionTiming? = nil, configuration: SessionConfiguration? = nil) -> HeroPresentation {
        HeroPresenter.presentation(for: .init(
            phase: phase,
            configuration: configuration ?? self.configuration,
            session: nil,
            timing: timing
        ))
    }

    private func configured(_ mode: ActivityMode, duration: SessionDuration = .indefinite) -> SessionConfiguration {
        var configuration = configuration
        configuration.mode = mode
        configuration.duration = duration
        return configuration
    }

    @Test func runningCountsDownToTheNextNudge() {
        let hero = present(.running, timing: timing(untilNext: .seconds(15), interval: .seconds(60)))
        #expect(hero.caption == "Next nudge in")
        #expect(hero.value == .countdown("0:15"))
        #expect(hero.progress == 0.25)
        #expect(hero.tone == .active)
        #expect(hero.durationDetail == "Until stopped")
        #expect(hero.accessibilityLabel.contains("15 seconds"))
    }

    @Test func boundedKeepAwakeShowsTimeRemaining() {
        let keepAwake = configured(.keepAwake, duration: .length(.clamped(minutes: 15)))
        let hero = present(.running, timing: timing(remaining: .seconds(450), length: .seconds(900)), configuration: keepAwake)
        #expect(hero.caption == "Time remaining")
        #expect(hero.value == .countdown("7:30"))
        #expect(hero.progress == 0.5)
        #expect(hero.durationDetail == "7:30 left")
        #expect(hero.symbolName == ActivityMode.keepAwake.symbolName)
    }

    @Test func unboundedKeepAwakeShowsElapsedTime() {
        let hero = present(.running, timing: timing(active: .seconds(754)), configuration: configured(.keepAwake))
        #expect(hero.caption == "Awake for")
        #expect(hero.value == .countdown("12:34"))
        #expect(hero.progress == 1)
    }

    @Test func waitingExplainsTheRealConditionWithoutACountdown() {
        let hero = present(.waitingForIdle)
        #expect(hero.value == .title("Waiting for idle"))
        #expect(hero.caption.isEmpty)
        #expect(hero.tone == .calm)
        #expect(hero.progress == 0)
        #expect(hero.detail.contains("1 minute"))
        #expect(hero.detail.contains("stays awake"))
    }

    @Test func waitingWithoutKeepAwakeDoesNotPromiseIt() {
        let hero = present(.waitingForIdle, configuration: configured(.moveCursor))
        #expect(!hero.detail.contains("awake"))
    }

    @Test func aSessionEndingBeforeTheNextNudgeSaysSo() {
        let hero = present(.running, timing: timing(
            untilNext: .seconds(50), interval: .seconds(60), remaining: .seconds(10), length: .seconds(60)
        ))
        #expect(hero.caption == "Session ends in")
        #expect(hero.value == .countdown("0:10"))
    }

    @Test func automaticPausesNameTheReasonAndHoldTheRing() {
        let hero = present(.paused(.lowBattery), timing: timing(untilNext: .seconds(30), interval: .seconds(60)))
        #expect(hero.value == .title("Battery low"))
        #expect(hero.detail.contains("charges"))
        #expect(hero.detail.contains("can sleep"))
        #expect(hero.progress == 0.5)
        #expect(hero.tone == .caution)
    }

    @Test func manualPausesSayTimeStandsStill() {
        let hero = present(.paused(.user), configuration: configured(.moveCursor))
        #expect(hero.value == .title("Paused"))
        #expect(hero.detail.contains("Time stays"))
        #expect(!hero.detail.contains("sleep"))
    }

    @Test func revokedAccessDuringASessionExplainsRecovery() {
        let hero = present(.permissionRequired, timing: timing(untilNext: .seconds(30), interval: .seconds(60)))
        #expect(hero.value == .title("Access needed"))
        #expect(hero.detail.contains("resumes"))
        #expect(hero.tone == .caution)
    }

    @Test func completionSummarizesTheSession() {
        let date = Date(timeIntervalSinceReferenceDate: 0)
        let summary = SessionSummary(mode: .both, startDate: date, endDate: date, activeDuration: .seconds(3_600), movementCount: 1)
        #expect(HeroPresenter.summaryText(summary).contains("1 nudge"))
    }

    @Test func completionWithoutNudgesOmitsTheCount() {
        let date = Date(timeIntervalSinceReferenceDate: 0)
        let summary = SessionSummary(mode: .both, startDate: date, endDate: date, activeDuration: .seconds(60), movementCount: 0)
        #expect(!HeroPresenter.summaryText(summary).contains("nudge"))
    }
}
