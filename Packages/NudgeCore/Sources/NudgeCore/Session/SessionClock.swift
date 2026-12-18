import Foundation

/// A point on a monotonic timeline, measured from the clock's reference point.
public struct SessionInstant: Comparable, Hashable, Sendable {
    public let offset: Duration

    public init(offset: Duration) {
        self.offset = offset
    }

    public static func + (lhs: SessionInstant, rhs: Duration) -> SessionInstant {
        SessionInstant(offset: lhs.offset + rhs)
    }

    public static func - (lhs: SessionInstant, rhs: Duration) -> SessionInstant {
        SessionInstant(offset: lhs.offset - rhs)
    }

    public static func - (lhs: SessionInstant, rhs: SessionInstant) -> Duration {
        lhs.offset - rhs.offset
    }

    public static func < (lhs: SessionInstant, rhs: SessionInstant) -> Bool {
        lhs.offset < rhs.offset
    }
}

/// Time source for scheduling. `now` must be monotonic and keep advancing while the Mac sleeps,
/// so deadlines that pass during sleep are detected on wake. `date` is wall-clock time.
public protocol SessionClock: Sendable {
    var now: SessionInstant { get }
    var date: Date { get }
    func sleep(until deadline: SessionInstant) async throws
}

/// The production clock, backed by `ContinuousClock` (advances during system sleep).
public struct ContinuousSessionClock: SessionClock {
    private static let tolerance: Duration = .milliseconds(100)
    private let clock = ContinuousClock()
    private let reference: ContinuousClock.Instant

    public init() {
        reference = clock.now
    }

    public var now: SessionInstant {
        SessionInstant(offset: reference.duration(to: clock.now))
    }

    public var date: Date { Date() }

    public func sleep(until deadline: SessionInstant) async throws {
        try await clock.sleep(until: reference.advanced(by: deadline.offset), tolerance: Self.tolerance)
    }
}

extension Duration {
    public var timeInterval: TimeInterval {
        let parts = components
        return TimeInterval(parts.seconds) + TimeInterval(parts.attoseconds) / 1e18
    }

    public init(timeInterval: TimeInterval) {
        self = .seconds(timeInterval)
    }
}
