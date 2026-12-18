public enum AppearanceMode: String, CaseIterable, Codable, Sendable {
    case system
    case light
    case dark
}

public enum MenuBarIconStyle: String, CaseIterable, Codable, Sendable {
    case cursor
    case mouse
    case dot
}

/// What, if anything, the menu bar shows next to the icon while a session runs.
public enum MenuBarCountdown: String, CaseIterable, Codable, Sendable {
    case hidden
    case nextMovement
    case sessionRemaining
}

public struct AppearancePreferences: Equatable, Sendable, Codable {
    public var theme: AppearanceMode
    public var menuBarIcon: MenuBarIconStyle
    public var menuBarCountdown: MenuBarCountdown

    public static let `default` = AppearancePreferences(theme: .system, menuBarIcon: .cursor, menuBarCountdown: .hidden)

    public init(theme: AppearanceMode, menuBarIcon: MenuBarIconStyle, menuBarCountdown: MenuBarCountdown) {
        self.theme = theme
        self.menuBarIcon = menuBarIcon
        self.menuBarCountdown = menuBarCountdown
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let fallback = Self.default
        theme = container.decode(forKey: .theme, default: fallback.theme)
        menuBarIcon = container.decode(forKey: .menuBarIcon, default: fallback.menuBarIcon)
        menuBarCountdown = container.decode(forKey: .menuBarCountdown, default: fallback.menuBarCountdown)
    }
}
