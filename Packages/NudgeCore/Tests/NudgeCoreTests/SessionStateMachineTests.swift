import Foundation
import Testing
@testable import NudgeCore

@Suite("Session state machine")
struct SessionStateMachineTests {
    private let start = SessionInstant(offset: .zero)
    private let startDate = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func session(_ configuration: SessionConfiguration = .default) -> ActiveSession {
        ActiveSession(configuration: configuration, startedAt: start, startDate: startDate)
    }

    @Test func startsInReady() {
        #expect(SessionStateMachine().phase == .ready)
    }

    @Test func startingEntersRunning() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        #expect(machine.phase == .running)
        #expect(machine.isActive)
    }

    @Test func cannotStartTwice() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        #expect(throws: SessionTransitionError.self) { try machine.start(session()) }
    }

    @Test func resumeRequiresAPausedSession() throws {
        var machine = SessionStateMachine()
        #expect(throws: SessionTransitionError.self) { try machine.resume(at: start) }
        try machine.start(session())
        #expect(throws: SessionTransitionError.self) { try machine.resume(at: start) }
    }

    @Test func pausingWithAReasonShowsThatReason() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        try machine.pause(.screenLocked, at: start)
        #expect(machine.phase == .paused(.screenLocked))
    }

    @Test func revokedAccessibilityShowsAsPermissionRequired() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        try machine.pause(.user, at: start)
        try machine.pause(.accessibilityRevoked, at: start)
        #expect(machine.phase == .permissionRequired)
        #expect(machine.isActive)
    }

    @Test func sessionResumesOnlyWhenEveryAutomaticReasonClears() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        try machine.pause(.screenLocked, at: start)
        try machine.pause(.lowBattery, at: start)

        try machine.clearPauseReason(.screenLocked, at: start)
        #expect(machine.phase == .paused(.lowBattery))

        try machine.clearPauseReason(.lowBattery, at: start)
        #expect(machine.phase == .running)
    }

    @Test func userResumeClearsAllReasons() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        try machine.pause(.screenLocked, at: start)
        try machine.pause(.user, at: start)
        try machine.resume(at: start)
        #expect(machine.phase == .running)
    }

    @Test func waitingForIdleIsOnlyPossibleWhenMovingAndRunning() throws {
        var keepAwake = SessionConfiguration.default
        keepAwake.mode = .keepAwake
        var machine = SessionStateMachine()
        try machine.start(session(keepAwake))
        #expect(throws: SessionTransitionError.self) { try machine.waitForIdle(recheckAt: start) }

        machine.reset()
        try machine.start(session())
        try machine.pause(.user, at: start)
        #expect(throws: SessionTransitionError.self) { try machine.waitForIdle(recheckAt: start) }
    }

    @Test func completingProducesASummary() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        let summary = try machine.complete(at: start + .seconds(90), date: startDate.addingTimeInterval(90))
        #expect(machine.phase == .completed)
        #expect(summary.activeDuration == .seconds(90))
        #expect(throws: SessionTransitionError.self) { try machine.complete(at: start, date: startDate) }
    }

    @Test func permissionFlowReturnsToReady() throws {
        var machine = SessionStateMachine()
        try machine.requirePermission()
        #expect(machine.phase == .permissionRequired)
        try machine.permissionGranted()
        #expect(machine.phase == .ready)
        #expect(throws: SessionTransitionError.self) { try machine.permissionGranted() }
    }

    @Test func failureAndResetAreAlwaysAllowed() throws {
        var machine = SessionStateMachine()
        try machine.start(session())
        machine.fail(.cursorUnavailable)
        #expect(machine.phase == .failed(.cursorUnavailable))
        machine.reset()
        #expect(machine.phase == .ready)
    }
}

@Suite("Session timeline")
struct ActiveSessionTests {
    private let t0 = SessionInstant(offset: .zero)
    private let startDate = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func makeSession(duration: SessionDuration = .indefinite, interval: Int = 60) throws -> ActiveSession {
        var configuration = SessionConfiguration.default
        configuration.duration = duration
        configuration.movement.interval = try MovementInterval(seconds: interval)
        return ActiveSession(configuration: configuration, startedAt: t0, startDate: startDate)
    }

    @Test func firstMovementIsOneIntervalAfterStart() throws {
        let session = try makeSession()
        #expect(session.timeUntilNextMovement(at: t0) == .seconds(60))
        #expect(session.nextDeadline(at: t0, date: startDate) == t0 + .seconds(60))
    }

    @Test func schedulingIsAnchoredSoDelaysDoNotDrift() throws {
        var session = try makeSession()
        let late = t0 + .milliseconds(60_700)
        session.recordMovement(scheduledFor: t0 + .seconds(60), at: late)
        #expect(session.nextDeadline(at: late, date: startDate) == t0 + .seconds(120))
    }

    @Test func missedMovementsAreDroppedInsteadOfReplayed() throws {
        var session = try makeSession()
        let afterSleep = t0 + .seconds(3_600)
        session.recordMovement(scheduledFor: t0 + .seconds(60), at: afterSleep)
        #expect(session.nextDeadline(at: afterSleep, date: startDate) == afterSleep + .seconds(60))
        #expect(session.movementCount == 1)
    }

    @Test func pauseFreezesRemainingTimes() throws {
        var session = try makeSession(duration: .length(.clamped(minutes: 15)))
        session.pause(.user, at: t0 + .seconds(20))
        let later = t0 + .seconds(500)
        #expect(session.timeUntilNextMovement(at: later) == .seconds(40))
        #expect(session.remaining(at: later, date: startDate) == .seconds(15 * 60 - 20))
        #expect(session.nextDeadline(at: later, date: startDate) == nil)
    }

    @Test func resumeRestoresTheRemainingCountdown() throws {
        var session = try makeSession()
        session.pause(.user, at: t0 + .seconds(20))
        let resumed = t0 + .seconds(500)
        session.resume(at: resumed)
        #expect(session.nextDeadline(at: resumed, date: startDate) == resumed + .seconds(40))
    }

    @Test func untilSessionsExpireOnTheWallClockEvenWhilePaused() throws {
        let end = startDate.addingTimeInterval(1_800)
        var session = try makeSession(duration: .until(TimeOfDay(date: end)))
        session.pause(.user, at: t0)
        let remaining = try #require(session.remaining(at: t0, date: startDate))
        #expect(remaining > .seconds(1_700) && remaining <= .seconds(1_800))
        #expect(session.nextDeadline(at: t0, date: startDate) != nil)
        #expect(session.isExpired(at: t0, date: startDate.addingTimeInterval(1_801)))
    }

    @Test func shorterIntervalTakesEffectImmediately() throws {
        var session = try makeSession()
        let now = t0 + .seconds(10)
        session.updateInterval(.seconds(15), at: now)
        #expect(session.timeUntilNextMovement(at: now) == .seconds(15))
    }

    @Test func longerIntervalKeepsTheCurrentCountdown() throws {
        var session = try makeSession(interval: 15)
        let now = t0 + .seconds(5)
        session.updateInterval(.seconds(300), at: now)
        #expect(session.timeUntilNextMovement(at: now) == .seconds(10))
    }

    @Test func keepAwakeSessionsNeverScheduleMovement() {
        var configuration = SessionConfiguration.default
        configuration.mode = .keepAwake
        let session = ActiveSession(configuration: configuration, startedAt: t0, startDate: startDate)
        #expect(session.movementInterval == nil)
        #expect(session.nextDeadline(at: t0, date: startDate) == nil)
    }
}
