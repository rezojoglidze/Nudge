import Foundation

/// How often the pointer is nudged while a session runs.
public struct MovementInterval: Hashable, Comparable, Sendable {
    public static let range: ClosedRange<Int> = 5...3_600
    public static let presets: [MovementInterval] = [15, 30, 60, 300].map(MovementInterval.init(uncheckedSeconds:))
    public static let `default` = MovementInterval(uncheckedSeconds: 60)

    public let seconds: Int

    public init(seconds: Int) throws(ConfigurationError) {
        guard Self.range.contains(seconds) else { throw .intervalOutOfRange(seconds: seconds) }
        self.seconds = seconds
    }

    public static func clamped(seconds: Int) -> MovementInterval {
        MovementInterval(uncheckedSeconds: seconds.clamped(to: range))
    }

    private init(uncheckedSeconds: Int) {
        seconds = uncheckedSeconds
    }

    public var duration: Duration { .seconds(seconds) }
    public var isPreset: Bool { Self.presets.contains(self) }

    public static func < (lhs: MovementInterval, rhs: MovementInterval) -> Bool {
        lhs.seconds < rhs.seconds
    }
}

extension MovementInterval: Codable {
    public init(from decoder: any Decoder) throws {
        try self.init(seconds: decoder.singleValueContainer().decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(seconds)
    }
}
