/// Tells real user input apart from Nudge's own pointer movement.
///
/// macOS reports only the time since the last input event, and events Nudge posts may count as input.
/// The tracker remembers when Nudge moved the pointer; an input event that falls inside one of those
/// windows is attributed to Nudge, so the user's idle time keeps growing across nudges.
public struct UserActivityTracker: Sendable {
    static let attributionTolerance: Duration = .milliseconds(250)
    static let retainedWindowCount = 8

    private var syntheticWindows: [ClosedRange<SessionInstant>] = []
    private var lastUserInput: SessionInstant?

    public init() {}

    public mutating func recordSyntheticInput(from start: SessionInstant, to end: SessionInstant) {
        syntheticWindows.append((start - Self.attributionTolerance)...(end + Self.attributionTolerance))
        if syntheticWindows.count > Self.retainedWindowCount {
            syntheticWindows.removeFirst(syntheticWindows.count - Self.retainedWindowCount)
        }
    }

    /// Records input that is known to come from the user, such as the pointer moving mid-nudge.
    public mutating func recordUserInput(at instant: SessionInstant) {
        lastUserInput = max(lastUserInput ?? instant, instant)
    }

    /// The user's idle time, given the system-wide time since the last input event.
    public mutating func userIdleTime(systemIdle: Duration, at now: SessionInstant) -> Duration {
        let lastInput = now - max(.zero, systemIdle)
        let syntheticWindow = syntheticWindows.last { $0.contains(lastInput) }
        if syntheticWindow == nil {
            recordUserInput(at: lastInput)
        }
        let reference = lastUserInput ?? syntheticWindow?.lowerBound ?? lastInput
        return max(.zero, now - reference)
    }
}
