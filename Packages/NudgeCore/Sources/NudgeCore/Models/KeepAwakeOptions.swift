/// Which power assertions a keep-awake session holds. At least one is always enabled.
public struct KeepAwakeOptions: Equatable, Sendable, Codable {
    public private(set) var preventSystemSleep: Bool
    public private(set) var preventDisplaySleep: Bool

    public static let `default` = KeepAwakeOptions(preventSystemSleep: true, preventDisplaySleep: false)

    public init(preventSystemSleep: Bool, preventDisplaySleep: Bool) {
        self.preventSystemSleep = preventSystemSleep || !preventDisplaySleep
        self.preventDisplaySleep = preventDisplaySleep
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            preventSystemSleep: container.decode(forKey: .preventSystemSleep, default: Self.default.preventSystemSleep),
            preventDisplaySleep: container.decode(forKey: .preventDisplaySleep, default: Self.default.preventDisplaySleep)
        )
    }

    /// Returns a copy with system-sleep prevention changed, or `self` if that would leave nothing enabled.
    public func settingPreventSystemSleep(_ enabled: Bool) -> KeepAwakeOptions {
        guard enabled || preventDisplaySleep else { return self }
        return KeepAwakeOptions(preventSystemSleep: enabled, preventDisplaySleep: preventDisplaySleep)
    }

    /// Returns a copy with display-sleep prevention changed, or `self` if that would leave nothing enabled.
    public func settingPreventDisplaySleep(_ enabled: Bool) -> KeepAwakeOptions {
        guard enabled || preventSystemSleep else { return self }
        return KeepAwakeOptions(preventSystemSleep: preventSystemSleep, preventDisplaySleep: enabled)
    }
}
