import Foundation
import NudgeCore
import os

/// A clock that only moves when a test advances it. Sleepers resume deterministically.
public final class ManualClock: SessionClock {
    private struct Sleeper: Sendable {
        let id: UUID
        let deadline: SessionInstant
        let continuation: CheckedContinuation<Void, any Error>
    }

    private struct State: Sendable {
        var now = SessionInstant(offset: .zero)
        var sleepers: [Sleeper] = []
        var cancelledBeforeRegistration: Set<UUID> = []
    }

    private enum Registration {
        case resumeNow
        case cancelNow
        case waiting
    }

    private let state = OSAllocatedUnfairLock(initialState: State())
    private let startDate: Date

    public init(startDate: Date = Date(timeIntervalSinceReferenceDate: 800_000_000)) {
        self.startDate = startDate
    }

    public var now: SessionInstant { state.withLock { $0.now } }
    public var date: Date { startDate.addingTimeInterval(now.offset.timeInterval) }
    public var pendingSleeperCount: Int { state.withLock { $0.sleepers.count } }

    public func sleep(until deadline: SessionInstant) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                let registration = state.withLock { state -> Registration in
                    if state.cancelledBeforeRegistration.remove(id) != nil { return .cancelNow }
                    if deadline <= state.now { return .resumeNow }
                    state.sleepers.append(Sleeper(id: id, deadline: deadline, continuation: continuation))
                    return .waiting
                }
                switch registration {
                case .resumeNow: continuation.resume()
                case .cancelNow: continuation.resume(throwing: CancellationError())
                case .waiting: break
                }
            }
        } onCancel: {
            let sleeper = state.withLock { state -> Sleeper? in
                if let index = state.sleepers.firstIndex(where: { $0.id == id }) {
                    return state.sleepers.remove(at: index)
                }
                state.cancelledBeforeRegistration.insert(id)
                return nil
            }
            sleeper?.continuation.resume(throwing: CancellationError())
        }
    }

    public func advance(by duration: Duration) {
        let due = state.withLock { state -> [Sleeper] in
            state.now = state.now + duration
            let now = state.now
            let due = state.sleepers.filter { $0.deadline <= now }
            state.sleepers.removeAll { $0.deadline <= now }
            return due
        }
        due.forEach { $0.continuation.resume() }
    }
}
