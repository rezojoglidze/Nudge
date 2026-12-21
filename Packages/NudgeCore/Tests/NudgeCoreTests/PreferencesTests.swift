import Foundation
import Testing
@testable import NudgeCore
import NudgeTestSupport

@Suite("Preferences persistence")
struct PreferencesCodingTests {
    private func roundTrip(_ preferences: NudgePreferences) throws -> NudgePreferences {
        try JSONDecoder().decode(NudgePreferences.self, from: JSONEncoder().encode(preferences))
    }

    @Test func defaultsSurviveARoundTrip() throws {
        #expect(try roundTrip(.default) == .default)
    }

    @Test func customValuesSurviveARoundTrip() throws {
        var preferences = NudgePreferences.default
        preferences.configuration.mode = .keepAwake
        preferences.configuration.duration = .until(try TimeOfDay(hour: 17, minute: 45))
        preferences.configuration.movement.interval = try MovementInterval(seconds: 45)
        preferences.configuration.movement.style = .circular
        preferences.keepAwake = KeepAwakeOptions(preventSystemSleep: false, preventDisplaySleep: true)
        preferences.appearance.menuBarCountdown = .sessionRemaining
        preferences.hasCompletedOnboarding = true
        #expect(try roundTrip(preferences) == preferences)
    }

    @Test func removedShortcutStaysRemoved() throws {
        var preferences = NudgePreferences.default
        preferences.shortcut = nil
        #expect(try roundTrip(preferences).shortcut == nil)
    }

    @Test func missingKeysFallBackToDefaults() throws {
        let decoded = try JSONDecoder().decode(NudgePreferences.self, from: Data("{}".utf8))
        #expect(decoded == .default)
    }

    @Test func invalidValuesFallBackWithoutResettingValidOnes() throws {
        let json = """
        {
          "configuration": { "mode": "keepAwake", "movement": { "interval": 2, "style": "zigzag", "distance": 12 } },
          "hasCompletedOnboarding": true
        }
        """
        let decoded = try JSONDecoder().decode(NudgePreferences.self, from: Data(json.utf8))
        #expect(decoded.configuration.mode == .keepAwake)
        #expect(decoded.configuration.movement.interval == .default)
        #expect(decoded.configuration.movement.style == MovementConfiguration.default.style)
        #expect(decoded.configuration.movement.distance.points == 12)
        #expect(decoded.hasCompletedOnboarding)
    }

    @Test func theMenuBarTipIsNewOnlyForPeopleWhoHaventOnboarded() throws {
        let returning = try JSONDecoder().decode(NudgePreferences.self, from: Data(#"{ "hasCompletedOnboarding": true }"#.utf8))
        #expect(returning.hasSeenMenuBarTip)
        let fresh = try JSONDecoder().decode(NudgePreferences.self, from: Data(#"{ "hasCompletedOnboarding": false }"#.utf8))
        #expect(!fresh.hasSeenMenuBarTip)

        var seen = NudgePreferences.default
        seen.hasSeenMenuBarTip = true
        #expect(try roundTrip(seen).hasSeenMenuBarTip)
    }

    @Test func analyticsConsentIsUndecidedUntilChosen() throws {
        let older = try JSONDecoder().decode(NudgePreferences.self, from: Data(#"{ "hasCompletedOnboarding": true }"#.utf8))
        #expect(older.analyticsConsent == .undecided)
        let unknown = try JSONDecoder().decode(NudgePreferences.self, from: Data(#"{ "analyticsConsent": "maybe" }"#.utf8))
        #expect(unknown.analyticsConsent == .undecided)

        var granted = NudgePreferences.default
        granted.analyticsConsent = .granted
        #expect(try roundTrip(granted).analyticsConsent == .granted)
    }
}

@Suite("Preferences controller")
@MainActor
struct PreferencesControllerTests {
    @Test func updatesArePersistedAndReported() {
        let store = InMemoryPreferencesStore()
        let controller = PreferencesController(store: store)
        var reported: (NudgePreferences, NudgePreferences)?
        controller.onChange = { reported = ($0, $1) }

        controller.update { $0.configuration.movement.style = .vertical }

        #expect(store.stored.configuration.movement.style == .vertical)
        #expect(reported?.0.configuration.movement.style == MovementConfiguration.default.style)
        #expect(reported?.1.configuration.movement.style == .vertical)
    }

    @Test func unchangedUpdatesAreIgnored() {
        let store = InMemoryPreferencesStore()
        let controller = PreferencesController(store: store)
        controller.update { _ in }
        #expect(store.saveCount == 0)
    }

    @Test func configurationIsRestoredWhenRemembered() {
        var saved = NudgePreferences.default
        saved.configuration.movement.style = .circular
        let controller = PreferencesController(store: InMemoryPreferencesStore(saved))
        #expect(controller.configuration.movement.style == .circular)
    }

    @Test func configurationResetsWhenNotRemembered() {
        var saved = NudgePreferences.default
        saved.rememberConfiguration = false
        saved.configuration.movement.style = .circular
        saved.appearance.theme = .dark
        let controller = PreferencesController(store: InMemoryPreferencesStore(saved))
        #expect(controller.configuration == .default)
        #expect(controller.preferences.appearance.theme == .dark)
    }
}
