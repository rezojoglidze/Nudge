/// Everything Nudge persists. Stored locally; never leaves the Mac.
public struct NudgePreferences: Equatable, Sendable, Codable {
    /// The popover configuration. Restored at launch only when `rememberConfiguration` is on.
    public var configuration: SessionConfiguration
    public var keepAwake: KeepAwakeOptions
    public var automation: AutomationPreferences
    public var appearance: AppearancePreferences
    /// `nil` means the user removed the shortcut.
    public var shortcut: GlobalShortcut?
    public var rememberConfiguration: Bool
    public var hasCompletedOnboarding: Bool

    public static let `default` = NudgePreferences(
        configuration: .default,
        keepAwake: .default,
        automation: .default,
        appearance: .default,
        shortcut: .default,
        rememberConfiguration: true,
        hasCompletedOnboarding: false
    )

    public init(
        configuration: SessionConfiguration,
        keepAwake: KeepAwakeOptions,
        automation: AutomationPreferences,
        appearance: AppearancePreferences,
        shortcut: GlobalShortcut?,
        rememberConfiguration: Bool,
        hasCompletedOnboarding: Bool
    ) {
        self.configuration = configuration
        self.keepAwake = keepAwake
        self.automation = automation
        self.appearance = appearance
        self.shortcut = shortcut
        self.rememberConfiguration = rememberConfiguration
        self.hasCompletedOnboarding = hasCompletedOnboarding
    }

    private enum CodingKeys: String, CodingKey {
        case configuration
        case keepAwake
        case automation
        case appearance
        case shortcut
        case rememberConfiguration
        case hasCompletedOnboarding
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        configuration = container.decode(forKey: .configuration, default: fallback.configuration)
        keepAwake = container.decode(forKey: .keepAwake, default: fallback.keepAwake)
        automation = container.decode(forKey: .automation, default: fallback.automation)
        appearance = container.decode(forKey: .appearance, default: fallback.appearance)
        shortcut = container.contains(.shortcut)
            ? (try? container.decodeIfPresent(GlobalShortcut.self, forKey: .shortcut)) ?? nil
            : fallback.shortcut
        rememberConfiguration = container.decode(forKey: .rememberConfiguration, default: fallback.rememberConfiguration)
        hasCompletedOnboarding = container.decode(forKey: .hasCompletedOnboarding, default: fallback.hasCompletedOnboarding)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(configuration, forKey: .configuration)
        try container.encode(keepAwake, forKey: .keepAwake)
        try container.encode(automation, forKey: .automation)
        try container.encode(appearance, forKey: .appearance)
        try container.encode(shortcut, forKey: .shortcut)
        try container.encode(rememberConfiguration, forKey: .rememberConfiguration)
        try container.encode(hasCompletedOnboarding, forKey: .hasCompletedOnboarding)
    }
}
