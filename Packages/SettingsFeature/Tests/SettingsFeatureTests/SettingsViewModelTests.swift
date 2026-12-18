import Foundation
import NudgeCore
import NudgeTestSupport
@testable import SettingsFeature
import Testing

@Suite("Settings view model")
@MainActor
struct SettingsViewModelTests {
    @MainActor
    private struct Fixture {
        let env: TestEnvironment
        let launchAtLogin: MockLaunchAtLogin
        let shortcuts: MockShortcutRegistrar
        let viewModel: SettingsViewModel

        init(preferences: NudgePreferences = .default) {
            env = TestEnvironment(preferences: preferences)
            launchAtLogin = MockLaunchAtLogin()
            shortcuts = MockShortcutRegistrar()
            viewModel = SettingsViewModel(
                preferences: env.preferences,
                engine: env.engine,
                launchAtLogin: launchAtLogin,
                shortcuts: shortcuts,
                permissions: env.permissions,
                notifier: env.notifier,
                appInfo: AppInfo(name: "Nudge", version: "1.0", build: "1", copyright: "©")
            )
        }
    }

    @Test func launchAtLoginTogglesTheLoginItem() {
        let fixture = Fixture()
        fixture.viewModel.launchesAtLogin = true
        #expect(fixture.launchAtLogin.status == .enabled)
        #expect(fixture.viewModel.launchesAtLogin)
        fixture.viewModel.launchesAtLogin = false
        #expect(!fixture.viewModel.launchesAtLogin)
    }

    @Test func launchAtLoginFailureIsExplained() {
        let fixture = Fixture()
        fixture.launchAtLogin.shouldFail = true
        fixture.viewModel.launchesAtLogin = true
        #expect(fixture.viewModel.launchAtLoginError != nil)
        #expect(!fixture.viewModel.launchesAtLogin)
    }

    @Test func approvalRequirementIsReflected() {
        let fixture = Fixture()
        fixture.launchAtLogin.status = .requiresApproval
        fixture.viewModel.refresh()
        #expect(fixture.viewModel.launchAtLoginStatus == .requiresApproval)
        #expect(fixture.viewModel.launchesAtLogin)
    }

    @Test func enablingNotificationsRequestsAuthorization() async {
        var preferences = NudgePreferences.default
        preferences.automation.notifyOnCompletion = false
        let fixture = Fixture(preferences: preferences)
        fixture.viewModel.notifiesOnCompletion = true
        await fixture.env.settle()
        #expect(fixture.env.notifier.authorizationRequestCount == 1)
        #expect(fixture.env.store.stored.automation.notifyOnCompletion)
    }

    @Test func customIntervalRejectsOutOfRangeValues() {
        let fixture = Fixture()
        fixture.viewModel.intervalChoice = .custom
        fixture.viewModel.customIntervalSeconds = 2
        #expect(fixture.viewModel.intervalError != nil)
        #expect(fixture.env.preferences.configuration.movement.interval == .default)

        fixture.viewModel.customIntervalSeconds = 45
        #expect(fixture.viewModel.intervalError == nil)
        #expect(fixture.env.preferences.configuration.movement.interval.seconds == 45)
    }

    @Test func choosingAPresetClearsCustomState() {
        let fixture = Fixture()
        fixture.viewModel.intervalChoice = .custom
        fixture.viewModel.customIntervalSeconds = 1
        fixture.viewModel.intervalChoice = .preset(MovementInterval.presets[1])
        #expect(fixture.viewModel.intervalChoice == .preset(MovementInterval.presets[1]))
        #expect(fixture.viewModel.intervalError == nil)
    }

    @Test func keepAwakeTogglesNeverBothTurnOff() {
        let fixture = Fixture()
        #expect(!fixture.viewModel.canTurnOffSystemSleep)
        fixture.viewModel.preventSystemSleep = false
        #expect(fixture.viewModel.preventSystemSleep)

        fixture.viewModel.preventDisplaySleep = true
        #expect(fixture.viewModel.canTurnOffSystemSleep)
        fixture.viewModel.preventSystemSleep = false
        #expect(!fixture.viewModel.preventSystemSleep)
        #expect(!fixture.viewModel.canTurnOffDisplaySleep)
    }

    @Test func modeLocksDuringASession() {
        let fixture = Fixture()
        #expect(!fixture.viewModel.isSessionActive)
        fixture.env.engine.start()
        #expect(fixture.viewModel.isSessionActive)
    }

    @Test func shortcutChangesAreRegisteredThenSaved() throws {
        let fixture = Fixture()
        let shortcut = try GlobalShortcut(keyCode: 0, modifiers: [.command, .option], keyLabel: "A")
        fixture.viewModel.setShortcut(shortcut)
        #expect(fixture.shortcuts.activeShortcut == shortcut)
        #expect(fixture.env.store.stored.shortcut == shortcut)
        #expect(fixture.viewModel.shortcutError == nil)
    }

    @Test func conflictingShortcutKeepsThePreviousOne() throws {
        let fixture = Fixture()
        try fixture.shortcuts.register(.default)
        fixture.shortcuts.failure = .alreadyInUse
        let shortcut = try GlobalShortcut(keyCode: 0, modifiers: [.command, .option], keyLabel: "A")

        fixture.viewModel.setShortcut(shortcut)

        #expect(fixture.viewModel.shortcutError != nil)
        #expect(fixture.env.store.stored.shortcut == .default)
    }

    @Test func removingTheShortcutUnregistersIt() throws {
        let fixture = Fixture()
        try fixture.shortcuts.register(.default)
        fixture.viewModel.setShortcut(nil)
        #expect(fixture.shortcuts.activeShortcut == nil)
        #expect(fixture.env.store.stored.shortcut == nil)
    }

    @Test func unregisteredSavedShortcutIsFlagged() {
        let fixture = Fixture()
        #expect(fixture.viewModel.isShortcutUnavailable)
        fixture.viewModel.restoreDefaultShortcut()
        #expect(!fixture.viewModel.isShortcutUnavailable)
    }

    @Test func recordingSuspendsAndRestoresTheGlobalShortcut() throws {
        let fixture = Fixture()
        fixture.viewModel.restoreDefaultShortcut()

        fixture.viewModel.shortcutRecordingDidChange(isRecording: true)
        #expect(fixture.shortcuts.activeShortcut == nil)

        fixture.viewModel.shortcutRecordingDidChange(isRecording: false)
        #expect(fixture.shortcuts.activeShortcut == .default)
    }

    @Test func appearanceChangesPersist() {
        let fixture = Fixture()
        fixture.viewModel.theme = .dark
        fixture.viewModel.menuBarIcon = .mouse
        fixture.viewModel.menuBarCountdown = .sessionRemaining
        #expect(fixture.env.store.stored.appearance == AppearancePreferences(theme: .dark, menuBarIcon: .mouse, menuBarCountdown: .sessionRemaining))
    }

    @Test func requestingAccessibilityOpensSystemSettings() {
        let fixture = Fixture()
        fixture.viewModel.requestAccessibility()
        #expect(fixture.env.permissions.requestCount == 1)
        #expect(fixture.env.permissions.openSettingsCount == 1)
    }
}

@Suite("Shortcut capture")
struct ShortcutCaptureTests {
    @Test func escapeCancels() {
        #expect(ShortcutCapture.interpret(keyCode: 53, modifiers: [], characters: nil) == .cancel)
    }

    @Test func deleteClears() {
        #expect(ShortcutCapture.interpret(keyCode: 51, modifiers: [], characters: nil) == .clear)
    }

    @Test func letterWithoutModifierIsRejected() {
        #expect(ShortcutCapture.interpret(keyCode: 45, modifiers: [], characters: "n") == .needsModifier)
        #expect(ShortcutCapture.interpret(keyCode: 45, modifiers: [.shift], characters: "N") == .needsModifier)
    }

    @Test func modifiedLetterIsRecordedWithAnUppercaseLabel() {
        let outcome = ShortcutCapture.interpret(keyCode: 45, modifiers: [.control, .option, .command], characters: "n")
        #expect(outcome == .record(.default))
    }

    @Test func specialKeysGetReadableLabels() throws {
        let outcome = ShortcutCapture.interpret(keyCode: 49, modifiers: [.option], characters: " ")
        guard case .record(let shortcut) = outcome else {
            Issue.record("Expected a recorded shortcut")
            return
        }
        #expect(shortcut.displayString == "⌥Space")
    }

    @Test func escapeWithModifiersIsAValidShortcut() {
        guard case .record = ShortcutCapture.interpret(keyCode: 53, modifiers: [.command], characters: nil) else {
            Issue.record("Expected ⌘⎋ to be recordable")
            return
        }
    }
}
