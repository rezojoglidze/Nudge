import Foundation

/// Why a session is paused. Several reasons can hold at once; the session resumes when none remain.
/// Declaration order is display priority.
public enum PauseReason: String, CaseIterable, Hashable, Sendable, Comparable {
    case accessibilityRevoked
    case screenLocked
    case lowBattery
    case onBatteryPower
    case user

    public static func < (lhs: PauseReason, rhs: PauseReason) -> Bool {
        let order = allCases
        return order.firstIndex(of: lhs) ?? 0 < order.firstIndex(of: rhs) ?? 0
    }
}

public enum SessionFailure: Error, Equatable, Sendable {
    /// The pointer position couldn't be read or movement events couldn't be created.
    case cursorUnavailable
    /// macOS refused the power assertion needed to keep the Mac awake.
    case sleepPreventionUnavailable
}

/// The user-facing state of Nudge.
public enum SessionPhase: Equatable, Sendable {
    case ready
    case running
    case waitingForIdle
    case paused(PauseReason)
    case permissionRequired
    case completed
    case failed(SessionFailure)

}

/// What happened in a session, for the completion notification.
public struct SessionSummary: Equatable, Sendable {
    public let mode: ActivityMode
    public let startDate: Date
    public let endDate: Date
    public let activeDuration: Duration
    public let movementCount: Int

    public init(mode: ActivityMode, startDate: Date, endDate: Date, activeDuration: Duration, movementCount: Int) {
        self.mode = mode
        self.startDate = startDate
        self.endDate = endDate
        self.activeDuration = activeDuration
        self.movementCount = movementCount
    }
}

/// Remaining times for display, computed on demand.
public struct SessionTiming: Equatable, Sendable {
    public let activeTime: Duration
    public let untilNextMovement: Duration?
    public let movementInterval: Duration?
    public let sessionRemaining: Duration?
    public let sessionLength: Duration?
    public let sessionEndDate: Date?

    public init(
        activeTime: Duration,
        untilNextMovement: Duration?,
        movementInterval: Duration?,
        sessionRemaining: Duration?,
        sessionLength: Duration?,
        sessionEndDate: Date?
    ) {
        self.activeTime = activeTime
        self.untilNextMovement = untilNextMovement
        self.movementInterval = movementInterval
        self.sessionRemaining = sessionRemaining
        self.sessionLength = sessionLength
        self.sessionEndDate = sessionEndDate
    }
}
