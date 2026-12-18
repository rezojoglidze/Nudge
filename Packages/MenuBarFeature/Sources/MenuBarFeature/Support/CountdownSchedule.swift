import Foundation
import SwiftUI

/// Ticks once a second, aligned to a deadline so the countdown changes exactly on its second boundaries.
/// When inactive it produces a single entry, so nothing re-renders.
struct CountdownSchedule: TimelineSchedule {
    let isActive: Bool
    let anchor: Date?

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> Entries {
        guard isActive else { return Entries(first: startDate, firstTick: nil) }
        let start = startDate.timeIntervalSinceReferenceDate
        let phase = (anchor ?? startDate).timeIntervalSinceReferenceDate
        var offset = (phase - start).truncatingRemainder(dividingBy: 1)
        if offset <= 0 { offset += 1 }
        let firstTick = Date(timeIntervalSinceReferenceDate: start + offset + Self.boundaryMargin)
        return Entries(first: startDate, firstTick: firstTick)
    }

    /// Lands just after the boundary, so a rounded-up countdown has already changed.
    private static let boundaryMargin: TimeInterval = 0.005

    struct Entries: Sequence, IteratorProtocol {
        private var pending: Date?
        private var nextTick: Date?

        init(first: Date, firstTick: Date?) {
            pending = first
            nextTick = firstTick
        }

        mutating func next() -> Date? {
            if let pending {
                self.pending = nil
                return pending
            }
            guard let tick = nextTick else { return nil }
            nextTick = tick.addingTimeInterval(1)
            return tick
        }
    }
}
