import CoreGraphics
import NudgeCore

/// Reads the time since the last hardware input. Only event *timestamps* are queried:
/// no event contents, no keystrokes, no event taps.
@MainActor
public final class HIDActivityMonitor: UserActivityMonitoring {
    private static let inputEventTypes: [CGEventType] = [
        .mouseMoved, .leftMouseDown, .leftMouseDragged, .rightMouseDown, .rightMouseDragged,
        .otherMouseDown, .otherMouseDragged, .scrollWheel, .keyDown, .flagsChanged,
    ]

    public init() {}

    public func timeSinceLastInput() -> Duration {
        let seconds = Self.inputEventTypes
            .map { CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: $0) }
            .min() ?? 0
        return Duration(timeInterval: seconds)
    }
}
