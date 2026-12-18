/// How the pointer moves. Changes apply immediately, even mid-session.
public struct MovementConfiguration: Equatable, Sendable, Codable {
    public var interval: MovementInterval
    public var style: MovementStyle
    public var distance: MovementDistance
    public var onlyWhenIdle: Bool
    public var idleThreshold: IdleThreshold

    public static let `default` = MovementConfiguration(
        interval: .default,
        style: .subtle,
        distance: .default,
        onlyWhenIdle: true,
        idleThreshold: .default
    )

    public init(
        interval: MovementInterval,
        style: MovementStyle,
        distance: MovementDistance,
        onlyWhenIdle: Bool,
        idleThreshold: IdleThreshold
    ) {
        self.interval = interval
        self.style = style
        self.distance = distance
        self.onlyWhenIdle = onlyWhenIdle
        self.idleThreshold = idleThreshold
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        interval = container.decode(forKey: .interval, default: fallback.interval)
        style = container.decode(forKey: .style, default: fallback.style)
        distance = container.decode(forKey: .distance, default: fallback.distance)
        onlyWhenIdle = container.decode(forKey: .onlyWhenIdle, default: fallback.onlyWhenIdle)
        idleThreshold = container.decode(forKey: .idleThreshold, default: fallback.idleThreshold)
    }
}
