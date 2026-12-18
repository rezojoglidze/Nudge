import CoreGraphics
import Foundation
import Testing
@testable import NudgeCore
import NudgeTestSupport

@Suite("Session engine")
@MainActor
struct SessionEngineTests {
    private func environment(
        mode: ActivityMode = .both,
        duration: SessionDuration = .indefinite,
        onlyWhenIdle: Bool = true,
        power: PowerStatus = .externalPower
    ) -> TestEnvironment {
        var preferences = NudgePreferences.default
        preferences.configuration.mode = mode
        preferences.configuration.duration = duration
        preferences.configuration.movement.onlyWhenIdle = onlyWhenIdle
        return TestEnvironment(preferences: preferences, power: power)
    }

    private func advanceAndProcess(_ env: TestEnvironment, by duration: Duration) async {
        env.clock.advance(by: duration)
        await env.engine.processDueWork()
    }

    // MARK: Starting

    @Test func startingWithoutAccessibilityRequiresPermission() {
        let env = environment(mode: .moveCursor)
        env.permissions.isTrusted = false

        env.engine.start()

        #expect(env.engine.phase == .permissionRequired)
        #expect(env.engine.activeSession == nil)
        #expect(env.sleepPreventer.currentRequest == .none)
    }

    @Test func grantingPermissionReturnsToReady() {
        let env = environment(mode: .moveCursor)
        env.permissions.isTrusted = false
        env.engine.start()

        env.permissions.isTrusted = true
        env.engine.refreshPermissionStatus()

        #expect(env.engine.phase == .ready)
    }

    @Test func switchingAwayFromMovementClearsAnInactivePermissionGate() {
        let env = environment(mode: .moveCursor)
        env.permissions.isTrusted = false
        env.engine.start()
        #expect(env.engine.phase == .permissionRequired)

        env.updateConfiguration { $0.mode = .keepAwake }

        #expect(env.engine.phase == .ready)
        env.engine.start()
        #expect(env.engine.phase == .running)
    }

    @Test func keepAwakeOnlyNeedsNoPermission() {
        let env = environment(mode: .keepAwake)
        env.permissions.isTrusted = false

        env.engine.start()

        #expect(env.engine.phase == .running)
        #expect(env.sleepPreventer.currentRequest.preventSystemSleep)
        #expect(env.engine.timing()?.untilNextMovement == nil)
    }

    @Test func movementOnlyModeHoldsNoPowerAssertion() {
        let env = environment(mode: .moveCursor)
        env.engine.start()
        #expect(env.sleepPreventer.currentRequest == .none)
    }

    @Test func startingSchedulesTheFirstMovement() {
        let env = environment()
        env.engine.start()
        #expect(env.engine.phase == .running)
        #expect(env.engine.timing()?.untilNextMovement == .seconds(60))
        #expect(env.engine.nextDeadline() == env.clock.now + .seconds(60))
    }

    // MARK: Movement scheduling

    @Test func movesWhenTheIntervalElapses() async {
        let env = environment()
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))

        #expect(env.cursor.moveCount == 1)
        #expect(env.cursor.movedPaths.first?.last == env.cursor.location)
        #expect(env.engine.timing()?.untilNextMovement == .seconds(60))
    }

    @Test func processingDelaysDoNotShiftTheSchedule() async {
        let env = environment()
        let start = env.clock.now
        env.engine.start()

        await advanceAndProcess(env, by: .milliseconds(60_800))

        #expect(env.engine.nextDeadline() == start + .seconds(120))
    }

    @Test func wakingFromSleepPerformsOneMovementNotABurst() async {
        let env = environment()
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(3_600))

        #expect(env.cursor.moveCount == 1)
        #expect(env.engine.nextDeadline() == env.clock.now + .seconds(60))
    }

    @Test func nothingHappensBeforeTheDeadline() async {
        let env = environment()
        env.engine.start()
        await advanceAndProcess(env, by: .seconds(59))
        #expect(env.cursor.moveCount == 0)
    }

    @Test func shorterIntervalReschedulesTheRunningSession() {
        let env = environment()
        env.engine.start()
        env.clock.advance(by: .seconds(10))

        env.updateConfiguration { $0.movement.interval = MovementInterval.presets[0] }

        #expect(env.engine.timing()?.untilNextMovement == .seconds(15))
    }

    // MARK: Idle detection

    @Test func waitsWhileTheUserIsActive() async {
        let env = environment()
        env.engine.start()
        env.clock.advance(by: .seconds(50))
        env.activity.simulateInput()

        await advanceAndProcess(env, by: .seconds(10))

        #expect(env.engine.phase == .waitingForIdle)
        #expect(env.cursor.moveCount == 0)
        #expect(env.engine.nextDeadline() == env.clock.now + .seconds(50))
    }

    @Test func resumesMovingOnceTheIdleThresholdIsReached() async {
        let env = environment()
        env.engine.start()
        env.clock.advance(by: .seconds(50))
        env.activity.simulateInput()
        await advanceAndProcess(env, by: .seconds(10))

        await advanceAndProcess(env, by: .seconds(50))

        #expect(env.engine.phase == .running)
        #expect(env.cursor.moveCount == 1)
        #expect(env.engine.timing()?.untilNextMovement == .seconds(60))
    }

    @Test func nudgesAreNotMistakenForUserActivity() async {
        let env = environment()
        env.cursor.onMove = { env.activity.simulateInput() }
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))
        await advanceAndProcess(env, by: .seconds(60))

        #expect(env.cursor.moveCount == 2)
        #expect(env.engine.phase == .running)
    }

    @Test func userTakingOverMidMovementSwitchesToWaiting() async {
        let env = environment()
        env.cursor.result = .interrupted
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))

        #expect(env.engine.phase == .waitingForIdle)
    }

    @Test func pressedMouseButtonSkipsTheMovement() async {
        let env = environment(onlyWhenIdle: false)
        env.cursor.isMouseButtonPressed = true
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))

        #expect(env.cursor.moveCount == 0)
        #expect(env.engine.phase == .running)
        #expect(env.engine.timing()?.untilNextMovement == .seconds(60))
    }

    @Test func turningOffIdleDetectionWhileWaitingMovesRightAway() async {
        let env = environment()
        env.engine.start()
        env.clock.advance(by: .seconds(30))
        env.activity.simulateInput()
        await advanceAndProcess(env, by: .seconds(30))
        #expect(env.engine.phase == .waitingForIdle)

        env.updateConfiguration { $0.movement.onlyWhenIdle = false }
        await env.engine.processDueWork()

        #expect(env.cursor.moveCount == 1)
        #expect(env.engine.phase == .running)
    }

    // MARK: Pause, resume, stop

    @Test func pauseFreezesTheCountdownAndReleasesAssertions() {
        let env = environment()
        env.engine.start()
        env.clock.advance(by: .seconds(20))

        env.engine.pause()
        env.clock.advance(by: .seconds(300))

        #expect(env.engine.phase == .paused(.user))
        #expect(env.engine.timing()?.untilNextMovement == .seconds(40))
        #expect(env.engine.nextDeadline() == nil)
        #expect(env.sleepPreventer.currentRequest == .none)
    }

    @Test func resumeRestoresCountdownAndAssertions() {
        let env = environment()
        env.engine.start()
        env.clock.advance(by: .seconds(20))
        env.engine.pause()
        env.clock.advance(by: .seconds(300))

        env.engine.resume()

        #expect(env.engine.phase == .running)
        #expect(env.engine.nextDeadline() == env.clock.now + .seconds(40))
        #expect(env.sleepPreventer.currentRequest.preventSystemSleep)
    }

    @Test func stopEndsTheSessionAndReleasesEverything() {
        let env = environment()
        env.engine.start()

        env.engine.stop()

        #expect(env.engine.phase == .ready)
        #expect(env.engine.nextDeadline() == nil)
        #expect(env.sleepPreventer.currentRequest == .none)
    }

    @Test func primaryActionCyclesStartPauseResume() {
        let env = environment()
        env.engine.performPrimaryAction()
        #expect(env.engine.phase == .running)
        env.engine.performPrimaryAction()
        #expect(env.engine.phase == .paused(.user))
        env.engine.performPrimaryAction()
        #expect(env.engine.phase == .running)
    }

    // MARK: Expiry

    @Test func fixedLengthSessionsCompleteAndNotify() async {
        let env = environment(duration: .length(.clamped(minutes: 15)))
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(15 * 60))
        await env.settle()

        #expect(env.engine.phase == .completed)
        #expect(env.engine.completedSummary?.activeDuration == .seconds(15 * 60))
        #expect(env.notifier.completedSummaries.count == 1)
        #expect(env.sleepPreventer.currentRequest == .none)
    }

    @Test func pausedTimeDoesNotCountTowardTheSessionLength() async {
        let env = environment(duration: .length(.clamped(minutes: 15)))
        env.engine.start()
        env.clock.advance(by: .seconds(5 * 60))
        env.engine.pause()
        env.clock.advance(by: .seconds(30 * 60))
        env.engine.resume()

        await advanceAndProcess(env, by: .seconds(9 * 60))

        #expect(env.engine.activeSession != nil)
        #expect(env.engine.timing()?.sessionRemaining == .seconds(60))
    }

    @Test func untilTimeSessionsEndWhilePaused() async {
        let env = environment(duration: .until(TimeOfDay(date: Date(timeIntervalSinceReferenceDate: 800_000_000 + 1_800))))
        env.engine.start()
        env.engine.pause()

        await advanceAndProcess(env, by: .seconds(1_801))

        #expect(env.engine.phase == .completed)
    }

    @Test func noNotificationWhenDisabled() async {
        let env = environment(duration: .length(.clamped(minutes: 1)))
        env.preferences.update { $0.automation.notifyOnCompletion = false }
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))
        await env.settle()

        #expect(env.engine.phase == .completed)
        #expect(env.notifier.completedSummaries.isEmpty)
    }

    @Test func acknowledgingCompletionReturnsToReady() async {
        let env = environment(duration: .length(.clamped(minutes: 1)))
        env.engine.start()
        await advanceAndProcess(env, by: .seconds(60))

        env.engine.acknowledgeCompletion()

        #expect(env.engine.phase == .ready)
    }

    // MARK: Permissions and failures

    @Test func revokedAccessPausesAndRecoversAutomatically() async {
        let env = environment()
        env.engine.start()
        env.permissions.isTrusted = false

        await advanceAndProcess(env, by: .seconds(60))
        #expect(env.engine.phase == .permissionRequired)
        #expect(env.engine.activeSession != nil)
        #expect(env.cursor.moveCount == 0)

        env.permissions.isTrusted = true
        env.engine.refreshPermissionStatus()
        #expect(env.engine.phase == .running)
    }

    @Test func undeliveredEventsWithoutAccessPauseTheSession() async {
        let env = environment()
        env.cursor.onMove = { env.permissions.isTrusted = false }
        env.cursor.result = .notDelivered
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))

        #expect(env.engine.phase == .permissionRequired)
    }

    @Test func unavailableCursorFailsTheSession() async {
        let env = environment()
        env.cursor.result = .unavailable
        env.engine.start()

        await advanceAndProcess(env, by: .seconds(60))

        #expect(env.engine.phase == .failed(.cursorUnavailable))
        #expect(env.sleepPreventer.currentRequest == .none)
    }

    @Test func refusedPowerAssertionFailsTheSession() {
        let env = environment(mode: .keepAwake)
        env.sleepPreventer.failure = SleepPreventionError(code: -1)

        env.engine.start()

        #expect(env.engine.phase == .failed(.sleepPreventionUnavailable))
        #expect(env.sleepPreventer.releaseAllCount == 1)
    }

    // MARK: Automation

    @Test func lockingAndUnlockingPausesAndResumes() {
        let env = environment()
        env.engine.start()

        env.systemEvents.send(.screenLocked)
        #expect(env.engine.phase == .paused(.screenLocked))

        env.systemEvents.send(.screenUnlocked)
        #expect(env.engine.phase == .running)
    }

    @Test func manualPauseSurvivesUnlocking() {
        let env = environment()
        env.engine.start()
        env.engine.pause()
        env.systemEvents.send(.screenLocked)
        env.systemEvents.send(.screenUnlocked)
        #expect(env.engine.phase == .paused(.user))
    }

    @Test func lowBatteryPausesAndChargingResumes() {
        let env = environment(power: PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 60))
        env.engine.start()

        env.power.simulate(PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 15))
        #expect(env.engine.phase == .paused(.lowBattery))

        env.power.simulate(PowerStatus(hasBattery: true, isOnBatteryPower: false, batteryLevel: 15))
        #expect(env.engine.phase == .running)
    }

    @Test func resumingOverridesAHeldConditionUntilItChanges() {
        let env = environment(power: PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 60))
        env.engine.start()
        env.power.simulate(PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 15))

        env.engine.resume()
        env.power.simulate(PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 14))

        #expect(env.engine.phase == .running)
    }

    @Test func startingWhileAConditionHoldsDoesNotPause() {
        let env = environment(power: PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 10))
        env.engine.start()
        #expect(env.engine.phase == .running)
    }

    @Test func keepAwakeChangesApplyImmediately() {
        let env = environment()
        env.engine.start()

        env.preferences.update { $0.keepAwake = $0.keepAwake.settingPreventDisplaySleep(true) }

        #expect(env.sleepPreventer.currentRequest == SleepPreventionRequest(preventSystemSleep: true, preventDisplaySleep: true))
    }

    // MARK: Preview

    @Test func previewMovesOnceWithoutStartingASession() async {
        let env = environment()
        let result = await env.engine.previewMovement()
        #expect(result == .moved)
        #expect(env.cursor.moveCount == 1)
        #expect(env.engine.phase == .ready)
    }

    @Test func previewRequiresPermission() async {
        let env = environment()
        env.permissions.isTrusted = false
        #expect(await env.engine.previewMovement() == .permissionRequired)
        #expect(env.cursor.moveCount == 0)
    }

    // MARK: Scheduler loop and lifecycle

    @Test func schedulerLoopDrivesMovementsFromTheClock() async {
        let env = environment()
        env.engine.start()
        await env.settle()

        env.clock.advance(by: .seconds(60))
        await env.settle()
        #expect(env.cursor.moveCount == 1)

        env.clock.advance(by: .seconds(60))
        await env.settle()
        #expect(env.cursor.moveCount == 2)
        #expect(env.clock.pendingSleeperCount == 1)
    }

    @Test func wakeNotificationTriggersExactlyOneCatchUp() async {
        let env = environment()
        env.engine.start()
        await env.settle()

        env.clock.advance(by: .seconds(1_800))
        env.systemEvents.send(.didWake)
        await env.settle()

        #expect(env.cursor.moveCount == 1)
        #expect(env.clock.pendingSleeperCount == 1)
    }

    @Test func stoppingCancelsTheScheduler() async {
        let env = environment()
        env.engine.start()
        await env.settle()

        env.engine.stop()
        await env.settle()
        env.clock.advance(by: .seconds(600))
        await env.settle()

        #expect(env.cursor.moveCount == 0)
        #expect(env.clock.pendingSleeperCount == 0)
    }

    @Test func shutdownReleasesAssertionsAndStopsMonitoring() {
        let env = environment()
        env.engine.start()

        env.engine.shutdown()

        #expect(env.sleepPreventer.currentRequest == .none)
        #expect(!env.power.isMonitoring)
        #expect(!env.systemEvents.isMonitoring)
    }
}
