/// What a session does while it runs.
public enum ActivityMode: String, CaseIterable, Codable, Sendable {
    case moveCursor
    case keepAwake
    case both

    public var movesCursor: Bool { self != .keepAwake }
    public var keepsAwake: Bool { self != .moveCursor }
}
