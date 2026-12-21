/// Whether usage statistics need an explicit yes before anything is sent.
///
/// In the EEA, the UK and Switzerland, storing an analytics identifier on the device needs prior consent
/// (ePrivacy Directive article 5(3) and its UK and Swiss equivalents), so statistics stay off there until
/// the person turns them on in Settings. Elsewhere they're on by default and can be turned off at any time.
/// The region comes from the Mac's own settings, never from the network, so nothing is sent to decide.
public struct AnalyticsPolicy: Equatable, Sendable {
    /// EEA members, the UK and Switzerland, by ISO 3166-1 region code.
    static let explicitConsentRegions: Set<String> = [
        "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IE", "IT", "LV", "LT",
        "LU", "MT", "NL", "PL", "PT", "RO", "SK", "SI", "ES", "SE",
        "IS", "LI", "NO",
        "GB", "CH",
    ]

    public let requiresExplicitConsent: Bool

    public init(requiresExplicitConsent: Bool) {
        self.requiresExplicitConsent = requiresExplicitConsent
    }

    /// An unknown region is treated as needing consent.
    public init(regionCode: String?) {
        requiresExplicitConsent = regionCode.map { Self.explicitConsentRegions.contains($0.uppercased()) } ?? true
    }

    /// Only a choice the person made, or the default where no consent is needed, allows collection.
    public func allowsCollection(_ consent: AnalyticsConsent) -> Bool {
        switch consent {
        case .granted: true
        case .denied: false
        case .undecided: !requiresExplicitConsent
        }
    }
}
