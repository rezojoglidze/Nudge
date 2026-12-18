/// Everything needed to start a session. Mode and duration are fixed once a session starts.
public struct SessionConfiguration: Equatable, Sendable, Codable {
    public var mode: ActivityMode
    public var duration: SessionDuration
    public var movement: MovementConfiguration

    public static let `default` = SessionConfiguration(mode: .both, duration: .default, movement: .default)

    public init(mode: ActivityMode, duration: SessionDuration, movement: MovementConfiguration) {
        self.mode = mode
        self.duration = duration
        self.movement = movement
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        mode = container.decode(forKey: .mode, default: fallback.mode)
        duration = container.decode(forKey: .duration, default: fallback.duration)
        movement = container.decode(forKey: .movement, default: fallback.movement)
    }
}
