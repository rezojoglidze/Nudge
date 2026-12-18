import Foundation
import NudgeCore

public enum CountdownFormatter {
    /// "0:42", "12:05", "1:02:33". Rounds up, so the display reads 0:00 exactly at the deadline.
    public static func string(for duration: Duration) -> String {
        let total = max(0, Int(duration.timeInterval.rounded(.up)))
        let hours = total / 3_600
        let minutes = total % 3_600 / 60
        let seconds = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, seconds)
            : String(format: "%d:%02d", minutes, seconds)
    }
}

public enum DurationText {
    /// "15 min", "1 hr", "1 hr, 30 min".
    public static func abbreviated(_ duration: Duration) -> String {
        duration.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated, maximumUnitCount: 2))
    }

    /// "15 seconds", "1 minute", "1 hour, 30 minutes".
    public static func spoken(_ duration: Duration) -> String {
        duration.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide, maximumUnitCount: 2))
    }
}

extension MovementInterval {
    /// Compact segment label: "15s", "1m", "5m", "1m 30s", "1h".
    public var shortLabel: String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        if seconds < 60 { return "\(seconds)s" }
        if remainder != 0 { return "\(minutes)m \(remainder)s" }
        if minutes % 60 == 0 { return "\(minutes / 60)h" }
        return "\(minutes)m"
    }

    /// "Every minute", "Every 15 seconds", "Every 5 minutes", "Every 1m 30s".
    public var everyLabel: String {
        switch seconds {
        case 60: "Every minute"
        case 3_600: "Every hour"
        case ..<60: "Every \(seconds) seconds"
        case _ where seconds % 60 == 0: "Every \(seconds / 60) minutes"
        default: "Every \(shortLabel)"
        }
    }
}

extension SessionLength {
    public var label: String { DurationText.abbreviated(duration) }
}

extension IdleThreshold {
    public var label: String { DurationText.abbreviated(duration) }
}

extension TimeOfDay {
    public func label(calendar: Calendar = .current) -> String {
        date(on: Date(), calendar: calendar).formatted(date: .omitted, time: .shortened)
    }
}

extension SessionDuration {
    public var label: String {
        switch self {
        case .length(let length): length.label
        case .until(let time): "Until \(time.label())"
        case .indefinite: "Until stopped"
        }
    }
}
