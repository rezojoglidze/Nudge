import Observation

/// The single source of truth for user preferences. Every change is persisted immediately.
@MainActor
@Observable
public final class PreferencesController {
    public private(set) var preferences: NudgePreferences

    /// Both editors must stay open when a custom value crosses a preset. Only the interval is persisted.
    public var prefersCustomInterval = false

    /// Called after every change with the previous and new values. Set once by the composition root.
    @ObservationIgnored public var onChange: ((_ old: NudgePreferences, _ new: NudgePreferences) -> Void)?

    private let store: any PreferencesStoring

    public init(store: any PreferencesStoring) {
        self.store = store
        var loaded = store.load()
        if !loaded.rememberConfiguration {
            loaded.configuration = .default
        }
        preferences = loaded
        prefersCustomInterval = !loaded.configuration.movement.interval.isPreset
    }

    public var configuration: SessionConfiguration { preferences.configuration }

    public func update(_ change: (inout NudgePreferences) -> Void) {
        var updated = preferences
        change(&updated)
        guard updated != preferences else { return }
        let previous = preferences
        preferences = updated
        store.save(updated)
        onChange?(previous, updated)
    }
}
