import Testing
@testable import NudgeCore
import NudgeTestSupport

@Suite("Session lifecycle events")
@MainActor
struct SessionLifecycleTests {
    @MainActor
    private final class Recorder {
        var events: [SessionLifecycleEvent] = []
    }

    private func environment(mode: ActivityMode = .both, duration: SessionDuration = .indefinite) -> (TestEnvironment, Recorder) {
        var preferences = NudgePreferences.default
        preferences.configuration.mode = mode
        preferences.configuration.duration = duration
        let env = TestEnvironment(preferences: preferences)
        let recorder = Recorder()
        env.engine.onLifecycleEvent = { recorder.events.append($0) }
        return (env, recorder)
    }

    private func reasons(_ events: [SessionLifecycleEvent]) -> [SessionEndReason] {
        events.compactMap { if case .ended(_, let reason) = $0 { reason } else { nil } }
    }

    @Test func startingAndStoppingReportOnce() {
        let (env, recorder) = environment()
        env.engine.start()
        env.engine.pause()
        env.engine.resume()
        env.engine.stop()

        #expect(recorder.events.count == 4)
        #expect(recorder.events.first == .started(env.preferences.configuration, keepAwake: env.preferences.preferences.keepAwake))
        #expect(recorder.events[1] == .paused(.user))
        #expect(recorder.events[2] == .resumed(after: .user))
        #expect(reasons(recorder.events) == [.stopped])
    }

    @Test func automaticPausesReportTheirReason() {
        let (env, recorder) = environment()
        env.engine.start()
        env.systemEvents.send(.screenLocked)
        env.systemEvents.send(.screenUnlocked)

        #expect(recorder.events.dropFirst().elementsEqual([.paused(.screenLocked), .resumed(after: .screenLocked)]))
    }

    @Test func completionReportsTheSummary() async {
        let (env, recorder) = environment(duration: .length(.clamped(minutes: 1)))
        env.engine.start()
        env.clock.advance(by: .seconds(60))
        await env.engine.processDueWork()

        guard case .ended(let summary, .completed) = recorder.events.last else {
            Issue.record("Expected a completed session, got \(recorder.events)")
            return
        }
        #expect(summary.activeDuration == .seconds(60))
    }

    @Test func aRefusedPowerAssertionStartsThenFails() {
        let (env, recorder) = environment(mode: .keepAwake)
        env.sleepPreventer.failure = SleepPreventionError(code: -1)
        env.engine.start()

        #expect(recorder.events.count == 2)
        #expect(reasons(recorder.events) == [.failed(.sleepPreventionUnavailable)])
    }

    @Test func missingAccessIsReportedOncePerBlock() {
        let (env, recorder) = environment(mode: .moveCursor)
        env.permissions.isTrusted = false
        env.engine.start()
        env.engine.start()

        #expect(recorder.events == [.accessNeeded(duringSession: false)])
    }

    @Test func revokedAccessIsReportedDuringTheSession() async {
        let (env, recorder) = environment()
        env.engine.start()
        env.permissions.isTrusted = false
        env.clock.advance(by: .seconds(60))
        await env.engine.processDueWork()

        #expect(recorder.events.last == .accessNeeded(duringSession: true))
    }

    @Test func quittingEndsARunningSession() {
        let (env, recorder) = environment()
        env.engine.shutdown()
        #expect(recorder.events.isEmpty)

        env.engine.start()
        env.engine.shutdown()
        #expect(reasons(recorder.events) == [.appQuit])
    }
}
