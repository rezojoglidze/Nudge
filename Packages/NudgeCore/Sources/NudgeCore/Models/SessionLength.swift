import Foundation

/// A fixed session duration, measured in minutes of active (unpaused) time.
public struct SessionLength: Hashable, Comparable, Sendable {
    public static let range: ClosedRange<Int> = 1...1_440
    public static let presets: [SessionLength] = [15, 30, 60, 120, 240].map(SessionLength.init(uncheckedMinutes:))

    public let minutes: Int

    public init(minutes: Int) throws(ConfigurationError) {
        guard Self.range.contains(minutes) else { throw .sessionLengthOutOfRange(minutes: minutes) }
        self.minutes = minutes
    }

    public static func clamped(minutes: Int) -> SessionLength {
        SessionLength(uncheckedMinutes: minutes.clamped(to: range))
    }

    private init(uncheckedMinutes: Int) {
        minutes = uncheckedMinutes
    }

    public var duration: Duration { .seconds(minutes * 60) }
    public var isPreset: Bool { Self.presets.contains(self) }

    public static func < (lhs: SessionLength, rhs: SessionLength) -> Bool {
        lhs.minutes < rhs.minutes
    }
}

extension SessionLength: Codable {
    public init(from decoder: any Decoder) throws {
        try self.init(minutes: decoder.singleValueContainer().decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(minutes)
    }
}
