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
        duration.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated, maximumUnitCount: 2).locale(Localization.locale))
    }

    /// "15 seconds", "1 minute", "1 hour, 30 minutes".
    public static func spoken(_ duration: Duration) -> String {
        duration.formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide, maximumUnitCount: 2).locale(Localization.locale))
    }
}

public enum TimeText {
    /// "5:30 PM", or "17:30" where the person's clock is 24-hour.
    public static func shortened(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: Localization.locale))
    }
}

extension MovementDistance {
    /// "8 pt".
    public var label: String { .localized("\(points) pt") }
}

extension MovementInterval {
    /// Compact segment label: "15s", "1m", "5m", "1m 30s", "1h".
    public var shortLabel: String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        if seconds < 60 { return .localized("\(seconds)s") }
        if remainder != 0 { return .localized("\(minutes)m \(remainder)s") }
        if minutes % 60 == 0 { return .localized("\(minutes / 60)h") }
        return .localized("\(minutes)m")
    }

    /// A chosen value: "5 sec", "1 min", "1 min 30 sec", "1 hr".
    public var valueLabel: String {
        let minutes = seconds / 60
        let remainder = seconds % 60
        if seconds < 60 { return .localized("\(seconds) sec") }
        if minutes == 60 { return .localized("\(1) hr") }
        return remainder == 0 ? .localized("\(minutes) min") : .localized("\(minutes) min \(remainder) sec")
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
        TimeText.shortened(date(on: Date(), calendar: calendar))
    }
}

extension SessionDuration {
    public var label: String {
        switch self {
        case .length(let length): length.label
        case .until(let time): .localized("Until \(time.label())")
        case .indefinite: .localized("Until stopped")
        }
    }
}
