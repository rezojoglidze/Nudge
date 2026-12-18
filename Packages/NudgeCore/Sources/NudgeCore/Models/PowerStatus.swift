/// A snapshot of the Mac's power source.
public struct PowerStatus: Equatable, Sendable {
    public var hasBattery: Bool
    public var isOnBatteryPower: Bool
    /// Battery charge from 0 to 100, or `nil` without a battery.
    public var batteryLevel: Int?

    public static let externalPower = PowerStatus(hasBattery: false, isOnBatteryPower: false, batteryLevel: nil)

    public init(hasBattery: Bool, isOnBatteryPower: Bool, batteryLevel: Int?) {
        self.hasBattery = hasBattery
        self.isOnBatteryPower = isOnBatteryPower
        self.batteryLevel = batteryLevel
    }
}
