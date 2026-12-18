import os

extension Logger {
    /// A logger under Nudge's subsystem. Messages stay in the local unified log.
    public static func nudge(_ category: String) -> Logger {
        Logger(subsystem: "com.joglika.nudge", category: category)
    }
}
