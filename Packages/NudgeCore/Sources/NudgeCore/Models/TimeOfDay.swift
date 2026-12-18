import Foundation

/// A wall-clock time used by "Until a specific time" sessions.
public struct TimeOfDay: Hashable, Sendable, Codable {
    public let hour: Int
    public let minute: Int

    public init(hour: Int, minute: Int) throws(ConfigurationError) {
        guard (0...23).contains(hour), (0...59).contains(minute) else {
            throw .invalidTimeOfDay(hour: hour, minute: minute)
        }
        self.hour = hour
        self.minute = minute
    }

    public init(date: Date, calendar: Calendar = .current) {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        hour = components.hour ?? 0
        minute = components.minute ?? 0
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            hour: container.decode(Int.self, forKey: .hour),
            minute: container.decode(Int.self, forKey: .minute)
        )
    }

    /// The first moment strictly after `date` that matches this time of day.
    public func nextOccurrence(after date: Date, calendar: Calendar = .current) -> Date {
        let components = DateComponents(hour: hour, minute: minute, second: 0)
        return calendar.nextDate(after: date, matching: components, matchingPolicy: .nextTime) ?? date
    }

    /// A date today (relative to `reference`) at this time, for pickers.
    public func date(on reference: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: reference) ?? reference
    }
}
