/// How long a session lasts.
public enum SessionDuration: Hashable, Sendable, Codable {
    /// Ends after this much active time. Paused time is not counted.
    case length(SessionLength)
    /// Ends at the next occurrence of this wall-clock time, paused or not.
    case until(TimeOfDay)
    /// Runs until the user stops it.
    case indefinite

    public static let `default`: SessionDuration = .indefinite
}
