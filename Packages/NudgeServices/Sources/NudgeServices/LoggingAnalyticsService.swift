import NudgeCore
import os

/// Writes every analytics event to the Xcode console, then hands it to the real provider, if any.
/// Debug builds pass none, so events are only logged and nothing leaves the Mac.
///
/// Debug-level messages show in Xcode and in Console with debug messages on; they aren't stored on disk.
@MainActor
public final class LoggingAnalyticsService: AnalyticsTracking {
    private let next: (any AnalyticsTracking)?
    private let logger = Logger.nudge("Analytics")

    public init(forwardingTo next: (any AnalyticsTracking)? = nil) {
        self.next = next
    }

    public func start() {
        logger.debug("[Analytics] on")
        next?.start()
    }

    public func stop() {
        logger.debug("[Analytics] off")
        next?.stop()
    }

    public func track(_ event: AnalyticsEvent) {
        logger.debug("\(Self.describe(event), privacy: .public)")
        next?.track(event)
    }

    /// The event name, then one property per line with the values lined up:
    ///
    ///     [Analytics] session_ended
    ///       ├ active_minutes : 0
    ///       └ mode           : moveCursor
    static func describe(_ event: AnalyticsEvent) -> String {
        let properties = event.properties.sorted { $0.key < $1.key }
        let width = properties.map(\.key.count).max() ?? 0
        let lines = properties.enumerated().map { index, property in
            let branch = index == properties.count - 1 ? "└" : "├"
            let key = property.key.padding(toLength: width, withPad: " ", startingAt: 0)
            return "  \(branch) \(key) : \(property.value)"
        }
        return (["[Analytics] \(event.name)"] + lines).joined(separator: "\n")
    }
}
