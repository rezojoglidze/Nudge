/// The path the pointer follows during a nudge.
public enum MovementStyle: String, CaseIterable, Codable, Sendable {
    /// A one-point move and back: imperceptible, but still registers as input.
    case subtle
    case circular
    case horizontal
    case vertical

    /// Whether the configurable distance affects this style.
    public var usesDistance: Bool { self != .subtle }
}
