import Foundation

/// How long the user must be inactive before Nudge starts moving the pointer.
public struct IdleThreshold: Hashable, Comparable, Sendable {
    public static let range: ClosedRange<Int> = 5...1_800
    public static let presets: [IdleThreshold] = [15, 30, 60, 120, 300].map(IdleThreshold.init(uncheckedSeconds:))
    public static let `default` = IdleThreshold(uncheckedSeconds: 60)

    public let seconds: Int

    public init(seconds: Int) throws(ConfigurationError) {
        guard Self.range.contains(seconds) else { throw .idleThresholdOutOfRange(seconds: seconds) }
        self.seconds = seconds
    }

    public static func clamped(seconds: Int) -> IdleThreshold {
        IdleThreshold(uncheckedSeconds: seconds.clamped(to: range))
    }

    private init(uncheckedSeconds: Int) {
        seconds = uncheckedSeconds
    }

    public var duration: Duration { .seconds(seconds) }

    public static func < (lhs: IdleThreshold, rhs: IdleThreshold) -> Bool {
        lhs.seconds < rhs.seconds
    }
}

extension IdleThreshold: Codable {
    public init(from decoder: any Decoder) throws {
        try self.init(seconds: decoder.singleValueContainer().decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(seconds)
    }
}
