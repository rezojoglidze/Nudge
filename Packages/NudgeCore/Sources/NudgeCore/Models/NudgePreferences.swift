/// Everything Nudge persists. Stored locally; never leaves the Mac.
public struct NudgePreferences: Equatable, Sendable, Codable {
    /// The popover configuration. Restored at launch only when `rememberConfiguration` is on.
    public var configuration: SessionConfiguration
    public var keepAwake: KeepAwakeOptions
    public var automation: AutomationPreferences
    public var appearance: AppearancePreferences
    public var language: AppLanguage
    /// `nil` means the user removed the shortcut.
    public var shortcut: GlobalShortcut?
    public var rememberConfiguration: Bool
    public var hasCompletedOnboarding: Bool
    /// The one-time note that Nudge lives in the menu bar has been seen.
    public var hasSeenMenuBarTip: Bool
    public var analyticsConsent: AnalyticsConsent

    public static let `default` = NudgePreferences(
        configuration: .default,
        keepAwake: .default,
        automation: .default,
        appearance: .default,
        language: .default,
        shortcut: .default,
        rememberConfiguration: true,
        hasCompletedOnboarding: false,
        hasSeenMenuBarTip: false,
        analyticsConsent: .undecided
    )

    public init(
        configuration: SessionConfiguration,
        keepAwake: KeepAwakeOptions,
        automation: AutomationPreferences,
        appearance: AppearancePreferences,
        language: AppLanguage,
        shortcut: GlobalShortcut?,
        rememberConfiguration: Bool,
        hasCompletedOnboarding: Bool,
        hasSeenMenuBarTip: Bool,
        analyticsConsent: AnalyticsConsent
    ) {
        self.configuration = configuration
        self.keepAwake = keepAwake
        self.automation = automation
        self.appearance = appearance
        self.language = language
        self.shortcut = shortcut
        self.rememberConfiguration = rememberConfiguration
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.hasSeenMenuBarTip = hasSeenMenuBarTip
        self.analyticsConsent = analyticsConsent
    }

    private enum CodingKeys: String, CodingKey {
        case configuration
        case keepAwake
        case automation
        case appearance
        case language
        case shortcut
        case rememberConfiguration
        case hasCompletedOnboarding
        case hasSeenMenuBarTip
        case analyticsConsent
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        configuration = container.decode(forKey: .configuration, default: fallback.configuration)
        keepAwake = container.decode(forKey: .keepAwake, default: fallback.keepAwake)
        automation = container.decode(forKey: .automation, default: fallback.automation)
        appearance = container.decode(forKey: .appearance, default: fallback.appearance)
        language = container.decode(forKey: .language, default: fallback.language)
        shortcut = container.contains(.shortcut)
            ? (try? container.decodeIfPresent(GlobalShortcut.self, forKey: .shortcut)) ?? nil
            : fallback.shortcut
        rememberConfiguration = container.decode(forKey: .rememberConfiguration, default: fallback.rememberConfiguration)
        hasCompletedOnboarding = container.decode(forKey: .hasCompletedOnboarding, default: fallback.hasCompletedOnboarding)
        // People who finished onboarding before the tip existed already know where Nudge lives.
        hasSeenMenuBarTip = container.decode(forKey: .hasSeenMenuBarTip, default: hasCompletedOnboarding)
        analyticsConsent = container.decode(forKey: .analyticsConsent, default: fallback.analyticsConsent)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(configuration, forKey: .configuration)
        try container.encode(keepAwake, forKey: .keepAwake)
        try container.encode(automation, forKey: .automation)
        try container.encode(appearance, forKey: .appearance)
        try container.encode(language, forKey: .language)
        try container.encode(shortcut, forKey: .shortcut)
        try container.encode(rememberConfiguration, forKey: .rememberConfiguration)
        try container.encode(hasCompletedOnboarding, forKey: .hasCompletedOnboarding)
        try container.encode(hasSeenMenuBarTip, forKey: .hasSeenMenuBarTip)
        try container.encode(analyticsConsent, forKey: .analyticsConsent)
    }
}
