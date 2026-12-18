import Foundation

/// How far, in points, the pointer travels from where it started.
public struct MovementDistance: Hashable, Comparable, Sendable {
    public static let range: ClosedRange<Int> = 1...64
    public static let `default` = MovementDistance(uncheckedPoints: 8)

    public let points: Int

    public init(points: Int) throws(ConfigurationError) {
        guard Self.range.contains(points) else { throw .distanceOutOfRange(points: points) }
        self.points = points
    }

    public static func clamped(points: Int) -> MovementDistance {
        MovementDistance(uncheckedPoints: points.clamped(to: range))
    }

    private init(uncheckedPoints: Int) {
        points = uncheckedPoints
    }

    public static func < (lhs: MovementDistance, rhs: MovementDistance) -> Bool {
        lhs.points < rhs.points
    }
}

extension MovementDistance: Codable {
    public init(from decoder: any Decoder) throws {
        try self.init(points: decoder.singleValueContainer().decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(points)
    }
}
