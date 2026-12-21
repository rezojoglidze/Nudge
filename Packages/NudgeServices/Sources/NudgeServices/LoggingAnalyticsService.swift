import NudgeCore
import os

/// Stands in for the real analytics in debug builds: events go to the local unified log, never the network,
/// so the taxonomy and the Settings switch can be checked in Console without polluting statistics.
@MainActor
public final class LoggingAnalyticsService: AnalyticsTracking {
    private let logger = Logger.nudge("Analytics")

    public init() {}

    public func start() { logger.debug("Analytics on") }
    public func stop() { logger.debug("Analytics off") }
    public func flush() {}

    public func track(_ event: AnalyticsEvent) {
        let properties = event.properties.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }
        logger.debug("\(event.name, privacy: .public) \(properties.joined(separator: " "), privacy: .public)")
    }
}
