import Foundation

/// A configuration value that falls outside the range Nudge supports.
public enum ConfigurationError: Error, Equatable, Sendable {
    case intervalOutOfRange(seconds: Int)
    case distanceOutOfRange(points: Int)
    case sessionLengthOutOfRange(minutes: Int)
    case idleThresholdOutOfRange(seconds: Int)
    case invalidTimeOfDay(hour: Int, minute: Int)
}

extension ConfigurationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .intervalOutOfRange:
            let range = MovementInterval.range
            return .localized("Choose an interval between \(range.lowerBound) seconds and \(range.upperBound / 60) minutes.")
        case .distanceOutOfRange:
            let range = MovementDistance.range
            return .localized("Choose a distance between \(range.lowerBound) and \(range.upperBound) points.")
        case .sessionLengthOutOfRange:
            let range = SessionLength.range
            return .localized("Choose a duration between \(range.lowerBound) minute and \(range.upperBound / 60) hours.")
        case .idleThresholdOutOfRange:
            let range = IdleThreshold.range
            return .localized("Choose an idle time between \(range.lowerBound) seconds and \(range.upperBound / 60) minutes.")
        case .invalidTimeOfDay:
            return .localized("Choose a valid time of day.")
        }
    }
}
