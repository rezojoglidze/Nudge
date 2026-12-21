/// A session milestone the engine reports to observers such as usage statistics.
public enum SessionLifecycleEvent: Equatable, Sendable {
    case started(SessionConfiguration, keepAwake: KeepAwakeOptions)
    case ended(SessionSummary, reason: SessionEndReason)
    /// Starting or continuing a session needs Accessibility access that is missing.
    case accessNeeded(duringSession: Bool)
}

public enum SessionEndReason: Equatable, Sendable {
    case completed
    case stopped
    case failed(SessionFailure)
    /// Nudge quit while the session was running.
    case appQuit
}
