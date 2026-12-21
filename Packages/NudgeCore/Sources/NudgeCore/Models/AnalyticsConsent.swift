/// The person's choice about anonymous usage statistics, from the switch in Settings.
public enum AnalyticsConsent: String, CaseIterable, Codable, Sendable {
    /// Never touched the switch. `AnalyticsPolicy` decides what that means where the Mac is set up.
    case undecided
    case granted
    case denied
}
