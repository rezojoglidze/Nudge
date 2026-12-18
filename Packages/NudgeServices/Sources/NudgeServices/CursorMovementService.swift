import CoreGraphics
import NudgeCore

/// Moves the pointer by posting mouse-moved events at the HID level, the same way a physical mouse does.
/// Requires Accessibility access. Never clicks, never types.
@MainActor
public final class CursorMovementService: CursorControlling {
    /// Stamped into `eventSourceUserData` so Nudge's events are identifiable.
    public static let eventTag: Int64 = 0x4E_55_44_47_45
    static let stepDelay: Duration = .milliseconds(12)
    /// How long to wait for the window server to apply a step. The first step waits longer, since a
    /// missing first move is how undelivered events (no Accessibility access) are detected.
    static let firstStepTimeout: Duration = .milliseconds(150)
    static let stepTimeout: Duration = .milliseconds(80)

    private enum Arrival {
        case arrived
        case unchanged
        case elsewhere
    }

    private let source: CGEventSource?

    public init() {
        source = CGEventSource(stateID: .privateState)
        // Real mouse and keyboard input must never be suppressed after a synthetic event.
        source?.localEventsSuppressionInterval = 0
    }

    public func currentLocation() -> CGPoint? {
        CGEvent(source: nil)?.location
    }

    public func displayBounds() -> [CGRect] {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &displays, &count) == .success else { return [] }
        return displays.prefix(Int(count)).map(CGDisplayBounds)
    }

    public var isMouseButtonPressed: Bool {
        [CGMouseButton.left, .right, .center].contains {
            CGEventSource.buttonState(.hidSystemState, button: $0)
        }
    }

    public func move(along path: [CGPoint]) async -> CursorMoveResult {
        guard var expected = currentLocation() else { return .unavailable }
        for (index, point) in path.enumerated() {
            guard let current = currentLocation() else { return .unavailable }
            guard current.isClose(to: expected) else { return .interrupted }
            guard post(point) else { return .unavailable }
            let isFirstStep = index == 0
            switch await arrival(at: point, from: expected, timeout: isFirstStep ? Self.firstStepTimeout : Self.stepTimeout) {
            case .arrived:
                expected = point
            case .unchanged:
                return isFirstStep ? .notDelivered : .interrupted
            case .elsewhere:
                return .interrupted
            }
        }
        return .completed
    }

    private func post(_ point: CGPoint) -> Bool {
        guard let event = CGEvent(
            mouseEventSource: source,
            mouseType: .mouseMoved,
            mouseCursorPosition: point,
            mouseButton: .left
        ) else { return false }
        event.setIntegerValueField(.eventSourceUserData, value: Self.eventTag)
        event.post(tap: .cghidEventTap)
        return true
    }

    /// Waits until the pointer reaches `target`, moves somewhere unexpected, or the timeout passes.
    private func arrival(at target: CGPoint, from previous: CGPoint, timeout: Duration) async -> Arrival {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        repeat {
            try? await Task.sleep(for: Self.stepDelay)
            guard let location = currentLocation() else { return .elsewhere }
            if location.isClose(to: target) { return .arrived }
            if !location.isClose(to: previous) { return .elsewhere }
        } while clock.now < deadline
        return .unchanged
    }
}

private extension CGPoint {
    /// Pointer positions snap to device pixels, so allow up to one point of rounding.
    func isClose(to other: CGPoint) -> Bool {
        abs(x - other.x) <= 1 && abs(y - other.y) <= 1
    }
}
