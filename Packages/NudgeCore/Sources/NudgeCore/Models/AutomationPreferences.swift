/// Conditions that pause a running session automatically, and session-end notifications.
public struct AutomationPreferences: Equatable, Sendable, Codable {
    public static let lowBatteryThresholdRange: ClosedRange<Int> = 5...50
    public static let lowBatteryThresholdOptions = [10, 20, 30]

    public var pauseWhenScreenLocked: Bool
    public var pauseOnLowBattery: Bool
    public var lowBatteryThreshold: Int {
        didSet { lowBatteryThreshold = lowBatteryThreshold.clamped(to: Self.lowBatteryThresholdRange) }
    }
    public var pauseOnBatteryPower: Bool
    public var notifyOnCompletion: Bool

    public static let `default` = AutomationPreferences(
        pauseWhenScreenLocked: true,
        pauseOnLowBattery: true,
        lowBatteryThreshold: 20,
        pauseOnBatteryPower: false,
        notifyOnCompletion: true
    )

    public init(
        pauseWhenScreenLocked: Bool,
        pauseOnLowBattery: Bool,
        lowBatteryThreshold: Int,
        pauseOnBatteryPower: Bool,
        notifyOnCompletion: Bool
    ) {
        self.pauseWhenScreenLocked = pauseWhenScreenLocked
        self.pauseOnLowBattery = pauseOnLowBattery
        self.lowBatteryThreshold = lowBatteryThreshold.clamped(to: Self.lowBatteryThresholdRange)
        self.pauseOnBatteryPower = pauseOnBatteryPower
        self.notifyOnCompletion = notifyOnCompletion
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        self.init(
            pauseWhenScreenLocked: container.decode(forKey: .pauseWhenScreenLocked, default: fallback.pauseWhenScreenLocked),
            pauseOnLowBattery: container.decode(forKey: .pauseOnLowBattery, default: fallback.pauseOnLowBattery),
            lowBatteryThreshold: container.decode(forKey: .lowBatteryThreshold, default: fallback.lowBatteryThreshold),
            pauseOnBatteryPower: container.decode(forKey: .pauseOnBatteryPower, default: fallback.pauseOnBatteryPower),
            notifyOnCompletion: container.decode(forKey: .notifyOnCompletion, default: fallback.notifyOnCompletion)
        )
    }
}
