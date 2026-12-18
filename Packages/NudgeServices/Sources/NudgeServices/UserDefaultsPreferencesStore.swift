import Foundation
import NudgeCore
import os

/// Stores preferences as versioned JSON in the app's local user defaults.
@MainActor
public final class UserDefaultsPreferencesStore: PreferencesStoring {
    public static let defaultKey = "preferences.v1"

    private let defaults: UserDefaults
    private let key: String
    private let logger = Logger.nudge("Preferences")

    public init(defaults: UserDefaults = .standard, key: String = defaultKey) {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> NudgePreferences {
        guard let data = defaults.data(forKey: key) else { return .default }
        do {
            return try JSONDecoder().decode(NudgePreferences.self, from: data)
        } catch {
            logger.error("Discarding unreadable preferences: \(error.localizedDescription, privacy: .public)")
            return .default
        }
    }

    public func save(_ preferences: NudgePreferences) {
        do {
            defaults.set(try JSONEncoder().encode(preferences), forKey: key)
        } catch {
            logger.error("Failed to save preferences: \(error.localizedDescription, privacy: .public)")
        }
    }
}
