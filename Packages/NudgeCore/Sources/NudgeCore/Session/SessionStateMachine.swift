import Foundation

public enum SessionState: Equatable, Sendable {
    case ready
    /// Starting needs Accessibility access that isn't granted yet. No session exists.
    case permissionRequired
    case active(ActiveSession)
    case completed(SessionSummary)
    case failed(SessionFailure)
}

public struct SessionTransitionError: Error, Equatable, Sendable {
    public let action: String
    public let phase: SessionPhase
}

/// The single source of truth for session state. Pure and synchronous: every transition is validated
/// against the current state and rejected with `SessionTransitionError` when it doesn't apply.
///
/// | From                                   | Transition                         | To                     |
/// |----------------------------------------|------------------------------------|------------------------|
/// | ready, completed, failed, permission   | `start`                            | running                |
/// | ready, completed, failed               | `requirePermission`                | permissionRequired     |
/// | permissionRequired                     | `permissionGranted`                | ready                  |
/// | running, waitingForIdle, paused        | `pause(reason)`                    | paused (or permission) |
/// | paused                                 | `clearPauseReason`, `resume`       | running                |
/// | running                                | `waitForIdle`                      | waitingForIdle         |
/// | waitingForIdle                         | `recordMovement`, `skipMovement`   | running                |
/// | running, waitingForIdle, paused        | `complete`                         | completed              |
/// | any                                    | `fail`                             | failed                 |
/// | any                                    | `reset`                            | ready                  |
public struct SessionStateMachine: Equatable, Sendable {
    public private(set) var state: SessionState = .ready

    public init() {}

    public var phase: SessionPhase {
        switch state {
        case .ready: .ready
        case .permissionRequired: .permissionRequired
        case .active(let session): session.phase
        case .completed: .completed
        case .failed(let failure): .failed(failure)
        }
    }

    public var activeSession: ActiveSession? {
        if case .active(let session) = state { session } else { nil }
    }

    public var isActive: Bool { activeSession != nil }

    // MARK: - Lifecycle

    public mutating func start(_ session: ActiveSession) throws(SessionTransitionError) {
        guard !isActive else { throw rejection("start") }
        state = .active(session)
    }

    public mutating func requirePermission() throws(SessionTransitionError) {
        guard !isActive else { throw rejection("requirePermission") }
        state = .permissionRequired
    }

    public mutating func permissionGranted() throws(SessionTransitionError) {
        guard case .permissionRequired = state else { throw rejection("permissionGranted") }
        state = .ready
    }

    @discardableResult
    public mutating func complete(at now: SessionInstant, date: Date) throws(SessionTransitionError) -> SessionSummary {
        guard let session = activeSession else { throw rejection("complete") }
        let summary = session.summary(endedAt: now, date: date)
        state = .completed(summary)
        return summary
    }

    public mutating func fail(_ failure: SessionFailure) {
        state = .failed(failure)
    }

    /// Ends any session and returns to `ready`. Valid from every state.
    public mutating func reset() {
        state = .ready
    }

    // MARK: - Pausing

    public mutating func pause(_ reason: PauseReason, at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("pause") { $0.pause(reason, at: now) }
    }

    /// Removes an automatic pause reason; the session resumes once no reasons remain.
    public mutating func clearPauseReason(_ reason: PauseReason, at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("clearPauseReason") { $0.clearPauseReason(reason, at: now) }
    }

    /// An explicit resume by the user clears every pause reason.
    public mutating func resume(at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("resume", requires: \.isPaused) { $0.resume(at: now) }
    }

    // MARK: - Movement

    public mutating func waitForIdle(recheckAt recheck: SessionInstant) throws(SessionTransitionError) {
        try modifySession("waitForIdle", requires: \.canMove) { $0.waitForIdle(recheckAt: recheck) }
    }

    public mutating func requestIdleRecheck(at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("requestIdleRecheck", requires: \.isRunningAndWaiting) { $0.requestIdleRecheck(at: now) }
    }

    public mutating func recordMovement(scheduledFor deadline: SessionInstant?, at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("recordMovement", requires: \.canMove) { $0.recordMovement(scheduledFor: deadline, at: now) }
    }

    public mutating func skipMovement(scheduledFor deadline: SessionInstant?, at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("skipMovement", requires: \.canMove) { $0.skipMovement(scheduledFor: deadline, at: now) }
    }

    public mutating func updateInterval(_ interval: Duration, at now: SessionInstant) throws(SessionTransitionError) {
        try modifySession("updateInterval") { $0.updateInterval(interval, at: now) }
    }

    // MARK: - Helpers

    private mutating func modifySession(
        _ action: String,
        requires precondition: (ActiveSession) -> Bool = { _ in true },
        _ body: (inout ActiveSession) -> Void
    ) throws(SessionTransitionError) {
        guard var session = activeSession, precondition(session) else { throw rejection(action) }
        body(&session)
        state = .active(session)
    }

    private func rejection(_ action: String) -> SessionTransitionError {
        SessionTransitionError(action: action, phase: phase)
    }
}

private extension ActiveSession {
    var canMove: Bool { !isPaused && movementInterval != nil }
    var isRunningAndWaiting: Bool { !isPaused && isWaitingForIdle }
}
