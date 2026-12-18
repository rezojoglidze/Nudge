/// Decides which automatic pause conditions currently hold.
public enum AutomationPolicy {
    public static func pauseReasons(
        isScreenLocked: Bool,
        power: PowerStatus,
        preferences: AutomationPreferences
    ) -> Set<PauseReason> {
        var reasons: Set<PauseReason> = []
        if preferences.pauseWhenScreenLocked, isScreenLocked {
            reasons.insert(.screenLocked)
        }
        if power.isOnBatteryPower {
            if preferences.pauseOnBatteryPower {
                reasons.insert(.onBatteryPower)
            }
            if preferences.pauseOnLowBattery, let level = power.batteryLevel, level <= preferences.lowBatteryThreshold {
                reasons.insert(.lowBattery)
            }
        }
        return reasons
    }
}
