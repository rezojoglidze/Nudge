import Foundation

/// A running, waiting, or paused session and all of its time accounting.
///
/// Time rules:
/// - Active time accumulates while the session is running or waiting for idle, including time the Mac
///   spends asleep. Paused time (manual or automatic) is never counted.
/// - `.length` sessions end after that much active time. `.until` sessions end at a wall-clock time,
///   even while paused.
/// - Movement deadlines are anchored to the previous deadline, so processing delays never accumulate.
///   If the next anchored deadline has already passed (for example after sleep), the schedule restarts
///   from now: missed movements are dropped, never replayed in a burst.
public struct ActiveSession: Equatable, Sendable, Identifiable {
    public let id: UUID
    public let mode: ActivityMode
    public let duration: SessionDuration
    public let startDate: Date
    /// The wall-clock end for `.until` sessions.
    public let endDate: Date?

    public private(set) var pauseReasons: Set<PauseReason> = []
    public private(set) var isWaitingForIdle = false
    public private(set) var movementCount = 0
    /// `nil` when the session doesn't move the pointer.
    public private(set) var movementInterval: Duration?

    private(set) var nextMovement: SessionInstant?
    private(set) var idleRecheck: SessionInstant?
    private var accumulatedActiveTime: Duration = .zero
    private var segmentStart: SessionInstant?
    private var pausedMovementRemaining: Duration?

    public init(
        id: UUID = UUID(),
        configuration: SessionConfiguration,
        startedAt now: SessionInstant,
        startDate: Date,
        calendar: Calendar = .current
    ) {
        self.id = id
        mode = configuration.mode
        duration = configuration.duration
        self.startDate = startDate
        if case .until(let time) = configuration.duration {
            endDate = time.nextOccurrence(after: startDate, calendar: calendar)
        } else {
            endDate = nil
        }
        segmentStart = now
        if configuration.mode.movesCursor {
            let interval = configuration.movement.interval.duration
            movementInterval = interval
            nextMovement = now + interval
        }
    }

    // MARK: - Queries

    public var isPaused: Bool { !pauseReasons.isEmpty }

    public var phase: SessionPhase {
        if let reason = pauseReasons.min() {
            return reason == .accessibilityRevoked ? .permissionRequired : .paused(reason)
        }
        return isWaitingForIdle ? .waitingForIdle : .running
    }

    public func activeTime(at now: SessionInstant) -> Duration {
        accumulatedActiveTime + (segmentStart.map { now - $0 } ?? .zero)
    }

    /// Time left before the session completes, or `nil` for sessions without an end.
    public func remaining(at now: SessionInstant, date: Date) -> Duration? {
        switch duration {
        case .indefinite:
            nil
        case .length(let length):
            max(.zero, length.duration - activeTime(at: now))
        case .until:
            endDate.map { max(.zero, Duration(timeInterval: $0.timeIntervalSince(date))) }
        }
    }

    public var totalLength: Duration? {
        switch duration {
        case .indefinite: nil
        case .length(let length): length.duration
        case .until: endDate.map { Duration(timeInterval: $0.timeIntervalSince(startDate)) }
        }
    }

    public func isExpired(at now: SessionInstant, date: Date) -> Bool {
        remaining(at: now, date: date) == .zero
    }

    public func timeUntilNextMovement(at now: SessionInstant) -> Duration? {
        if isPaused { return pausedMovementRemaining }
        return nextMovement.map { max(.zero, $0 - now) }
    }

    public func timing(at now: SessionInstant, date: Date) -> SessionTiming {
        let remaining = remaining(at: now, date: date)
        let projectedEnd: Date? = switch duration {
        case .indefinite: nil
        case .until: endDate
        case .length: remaining.map { date.addingTimeInterval($0.timeInterval) }
        }
        return SessionTiming(
            activeTime: activeTime(at: now),
            untilNextMovement: timeUntilNextMovement(at: now),
            movementInterval: movementInterval,
            sessionRemaining: remaining,
            sessionLength: totalLength,
            sessionEndDate: projectedEnd
        )
    }

    func isMovementDue(at now: SessionInstant) -> Bool {
        guard !isPaused, let nextMovement else { return false }
        return now >= nextMovement
    }

    func isIdleRecheckDue(at now: SessionInstant) -> Bool {
        guard !isPaused, isWaitingForIdle, let idleRecheck else { return false }
        return now >= idleRecheck
    }

    /// The earliest moment the engine must wake up to act on this session.
    func nextDeadline(at now: SessionInstant, date: Date) -> SessionInstant? {
        var candidates: [SessionInstant] = []
        let expiryAppliesWhilePaused = if case .until = duration { true } else { false }
        if let remaining = remaining(at: now, date: date), !isPaused || expiryAppliesWhilePaused {
            candidates.append(now + remaining)
        }
        if !isPaused {
            if let nextMovement { candidates.append(nextMovement) }
            if isWaitingForIdle, let idleRecheck { candidates.append(idleRecheck) }
        }
        return candidates.min()
    }

    func summary(endedAt now: SessionInstant, date: Date) -> SessionSummary {
        SessionSummary(
            mode: mode,
            startDate: startDate,
            endDate: date,
            activeDuration: activeTime(at: now),
            movementCount: movementCount
        )
    }

    // MARK: - Mutations (driven by SessionStateMachine)

    mutating func pause(_ reason: PauseReason, at now: SessionInstant) {
        if pauseReasons.isEmpty {
            if let segmentStart { accumulatedActiveTime += now - segmentStart }
            segmentStart = nil
            pausedMovementRemaining = isWaitingForIdle ? nil : nextMovement.map { max(.zero, $0 - now) }
            nextMovement = nil
            idleRecheck = nil
            isWaitingForIdle = false
        }
        pauseReasons.insert(reason)
    }

    mutating func clearPauseReason(_ reason: PauseReason, at now: SessionInstant) {
        guard pauseReasons.remove(reason) != nil, pauseReasons.isEmpty else { return }
        resumeTimers(at: now)
    }

    mutating func resume(at now: SessionInstant) {
        pauseReasons.removeAll()
        resumeTimers(at: now)
    }

    mutating func waitForIdle(recheckAt recheck: SessionInstant) {
        isWaitingForIdle = true
        nextMovement = nil
        idleRecheck = recheck
    }

    mutating func requestIdleRecheck(at now: SessionInstant) {
        idleRecheck = now
    }

    mutating func recordMovement(scheduledFor deadline: SessionInstant?, at now: SessionInstant) {
        movementCount += 1
        scheduleNextMovement(after: deadline, at: now)
    }

    mutating func skipMovement(scheduledFor deadline: SessionInstant?, at now: SessionInstant) {
        scheduleNextMovement(after: deadline, at: now)
    }

    mutating func updateInterval(_ interval: Duration, at now: SessionInstant) {
        guard movementInterval != nil else { return }
        movementInterval = interval
        if isPaused {
            pausedMovementRemaining = pausedMovementRemaining.map { min($0, interval) }
        } else if let nextMovement {
            self.nextMovement = min(nextMovement, now + interval)
        }
    }

    private mutating func resumeTimers(at now: SessionInstant) {
        segmentStart = now
        if let movementInterval {
            nextMovement = now + (pausedMovementRemaining ?? movementInterval)
        }
        pausedMovementRemaining = nil
    }

    private mutating func scheduleNextMovement(after deadline: SessionInstant?, at now: SessionInstant) {
        guard let movementInterval else { return }
        isWaitingForIdle = false
        idleRecheck = nil
        if let deadline, deadline + movementInterval > now {
            nextMovement = deadline + movementInterval
        } else {
            nextMovement = now + movementInterval
        }
    }
}
