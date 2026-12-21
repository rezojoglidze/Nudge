/// A session milestone the engine reports to observers such as usage statistics.
public enum SessionLifecycleEvent: Equatable, Sendable {
    case started(SessionConfiguration, keepAwake: KeepAwakeOptions)
    case ended(SessionSummary, reason: SessionEndReason)
    /// Starting or continuing a session needs Accessibility access that is missing.
    case accessNeeded(duringSession: Bool)
    /// A running session paused. Missing access is reported as `accessNeeded` instead.
    case paused(PauseReason)
    /// A paused session runs again; `after` is what it was paused for.
    case resumed(after: PauseReason)
}

public enum SessionEndReason: Equatable, Sendable {
    case completed
    case stopped
    case failed(SessionFailure)
    /// Nudge quit while the session was running.
    case appQuit
}
