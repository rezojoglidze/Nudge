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

        let usage = MockUsageRecorder()

        init(preferences: NudgePreferences = .default, analyticsPolicy: AnalyticsPolicy? = nil) {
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
                appInfo: AppInfo(name: "Nudge", version: "1.0", build: "1", copyright: "©"),
                analyticsPolicy: analyticsPolicy,
                usage: usage
            )
        }
    }

    @Test func everyPaneHasATitleExceptAbout() {
        #expect(SettingsViewModel.Pane.allCases.filter(\.showsTitle).count == 5)
        #expect(!SettingsViewModel.Pane.about.showsTitle)
        #expect(Fixture().viewModel.appInfo.versionLine == "Version 1.0 · Build 1")
    }

    @Test func languageChoiceIsSavedImmediately() {
        let fixture = Fixture()
        #expect(fixture.viewModel.language == .english)
        fixture.viewModel.language = .georgian
        #expect(fixture.viewModel.language == .georgian)
        #expect(fixture.env.store.load().language == .georgian)
    }

    @Test func onlyAVisiblePageCountsAsViewed() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        viewModel.selectedPane = .power
        #expect(fixture.usage.screens.isEmpty)

        viewModel.setVisible(true)
        viewModel.selectedPane = .power
        viewModel.selectedPane = .about
        #expect(fixture.usage.screens == [.settingsPower, .settingsAbout])

        viewModel.setVisible(false)
        viewModel.setVisible(true)
        #expect(fixture.usage.screens == [.settingsPower, .settingsAbout, .settingsAbout])
    }

    @Test func aLaunchAtLoginChangeIsReportedOnlyWhenItWorks() {
        let fixture = Fixture()
        fixture.viewModel.launchesAtLogin = true
        fixture.launchAtLogin.shouldFail = true
        fixture.viewModel.launchesAtLogin = false
        #expect(fixture.usage.settings.map(\.0) == [.launchAtLogin])
        #expect(fixture.usage.settings.map(\.1) == [.bool(true)])
    }

    @Test func eachOpeningAsksTheWindowToComeForward() {
        let fixture = Fixture()
        #expect(fixture.viewModel.frontRequest == 0)
        fixture.viewModel.bringToFront()
        fixture.viewModel.bringToFront()
        #expect(fixture.viewModel.frontRequest == 2)
    }

    @Test func buildsWithoutAnalyticsHideTheSwitch() {
        let fixture = Fixture()
        #expect(!fixture.viewModel.isAnalyticsAvailable)
        #expect(!fixture.viewModel.sharesAnalytics)
    }

    @Test func theSwitchShowsTheRegionalDefaultAndSavesChanges() {
        let optOut = Fixture(analyticsPolicy: AnalyticsPolicy(requiresExplicitConsent: false))
        #expect(optOut.viewModel.isAnalyticsAvailable)
        #expect(optOut.viewModel.sharesAnalytics)
        optOut.viewModel.sharesAnalytics = false
        #expect(optOut.env.store.load().analyticsConsent == .denied)
        #expect(!optOut.viewModel.sharesAnalytics)

        let optIn = Fixture(analyticsPolicy: AnalyticsPolicy(requiresExplicitConsent: true))
        #expect(!optIn.viewModel.sharesAnalytics)
        optIn.viewModel.sharesAnalytics = true
        #expect(optIn.env.store.load().analyticsConsent == .granted)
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

    @Test func customIntervalIntentIsSharedAndNotPersisted() {
        let fixture = Fixture()
        let preferences = fixture.env.preferences
        fixture.viewModel.intervalChoice = .custom
        #expect(preferences.prefersCustomInterval)
        #expect(fixture.env.store.saveCount == 0)

        preferences.prefersCustomInterval = false
        #expect(fixture.viewModel.intervalChoice == .preset(.default))
        fixture.env.updateConfiguration { $0.movement.interval = .clamped(seconds: 27) }
        #expect(fixture.viewModel.intervalChoice == .custom)
        fixture.viewModel.customIntervalText = "30"
        #expect(preferences.prefersCustomInterval)
        #expect(fixture.viewModel.intervalChoice == .custom)
        fixture.viewModel.intervalChoice = .preset(.default)
        #expect(!preferences.prefersCustomInterval)
    }

    @Test func invalidSecondsStayEditableWithoutChangingTheSession() {
        let fixture = Fixture()
        let model = fixture.viewModel
        model.intervalChoice = .custom
        for draft in ["", "4", "5.5", "1m", "3601"] {
            model.customIntervalText = draft
            #expect(model.customIntervalText == draft)
            #expect(model.intervalError != nil)
            #expect(fixture.env.store.saveCount == 0)
        }
        model.clearIntervalDraft()
        #expect(model.customIntervalText == "60")
        #expect(model.intervalError == nil)
        for seconds in [5, 3_600] {
            model.customIntervalText = String(seconds)
            #expect(model.customIntervalSeconds == seconds)
            #expect(model.intervalError == nil)
        }
    }

    @Test func movementEditingIsSafeAndOnlyTheRealTestAsksForAccess() async {
        let fixture = Fixture()
        let model = fixture.viewModel
        fixture.env.permissions.isTrusted = false
        model.refresh()
        model.style = .horizontal
        model.distance = 24
        model.onlyWhenIdle = false
        #expect(fixture.env.permissions.requestCount == 0)
        #expect(fixture.env.cursor.moveCount == 0)

        await model.previewMovement()
        #expect(fixture.env.permissions.requestCount == 1)
        #expect(fixture.env.permissions.openSettingsCount == 1)
        #expect(model.pointerTestError != nil)
        fixture.env.permissions.isTrusted = true
        model.refresh()
        #expect(model.pointerTestError == nil)
        #expect(fixture.env.cursor.moveCount == 0)

        await model.previewMovement()
        #expect(fixture.env.cursor.moveCount == 1)
        #expect(fixture.env.permissions.requestCount == 1)
        #expect(model.pointerTestError == nil)
    }

    @Test func pointerTestReportsFailuresAndClearsThemAfterSuccess() async {
        let fixture = Fixture()
        for result in [CursorMoveResult.interrupted, .notDelivered, .unavailable] {
            fixture.env.cursor.result = result
            await fixture.viewModel.previewMovement()
            #expect(fixture.viewModel.pointerTestError != nil)
        }
        #expect(fixture.env.permissions.requestCount == 0)
        fixture.env.cursor.result = .completed
        await fixture.viewModel.previewMovement()
        #expect(fixture.viewModel.pointerTestError == nil)
    }

    @Test func returningWithAccessClearsTheEnginesPermissionGate() {
        let fixture = Fixture()
        fixture.env.permissions.isTrusted = false
        fixture.env.engine.start()
        #expect(fixture.env.engine.phase == .permissionRequired)
        fixture.env.permissions.isTrusted = true
        fixture.viewModel.refresh()
        #expect(fixture.viewModel.isAccessibilityTrusted)
        #expect(fixture.env.engine.phase == .ready)
        #expect(fixture.env.permissions.requestCount == 0)
    }

    @Test func hiddenMovementOptionsKeepTheirValues() {
        let model = Fixture().viewModel
        model.style = .vertical
        model.distance = 23
        model.style = .subtle
        #expect(model.distanceLabel == "23 pt")
        #expect(!model.distanceEnabled)
        model.style = .vertical
        #expect(model.distanceLabel == "23 pt")
        model.idleThreshold = .clamped(seconds: 90)
        model.onlyWhenIdle = false
        model.onlyWhenIdle = true
        #expect(model.idleThreshold.seconds == 90)
        #expect(model.idleThresholdOptions.contains(model.idleThreshold))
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
        fixture.viewModel.mode = .moveCursor
        #expect(fixture.env.preferences.configuration.mode == .both)
        fixture.env.engine.stop()
    }

    @Test func powerUsesLiveSessionModeAndReleasesEffectsWhenPaused() {
        let fixture = Fixture()
        let model = fixture.viewModel
        #expect(model.powerStatus.contains("No session"))
        fixture.env.engine.start()
        fixture.env.updateConfiguration { $0.mode = .moveCursor }
        #expect(model.mode == .both)
        #expect(model.showsSleepOptions)
        #expect(model.powerStatus.contains("keeping your Mac awake"))
        model.preventDisplaySleep = true
        #expect(model.powerStatus.contains("Mac and display"))
        model.preventSystemSleep = false
        #expect(model.powerStatus.contains("keeping your display awake"))
        fixture.env.engine.pause()
        #expect(model.powerStatus.contains("paused"))
        #expect(fixture.env.sleepPreventer.currentRequest == .none)
        fixture.env.engine.stop()

        #expect(!model.showsSleepOptions)
        fixture.env.engine.start()
        #expect(model.powerStatus.contains("isn’t preventing sleep"))
        #expect(fixture.env.sleepPreventer.currentRequest == .none)
        fixture.env.engine.stop()
        model.mode = .keepAwake
        #expect(model.showsSleepOptions)
        #expect(model.preventDisplaySleep && !model.preventSystemSleep)
    }

    @Test func waitingForIdleStillKeepsTheMacAwake() async {
        let fixture = Fixture()
        fixture.env.engine.start()
        fixture.env.clock.advance(by: .seconds(60))
        fixture.env.activity.simulateInput()
        await fixture.env.settle()
        #expect(fixture.env.engine.phase == .waitingForIdle)
        #expect(fixture.env.sleepPreventer.currentRequest.preventSystemSleep)
        #expect(fixture.viewModel.powerStatus.contains("keeping your Mac awake"))
        fixture.env.engine.stop()
    }

    @Test func overlappingBatteryRulesDoNotDiscardTheLowBatteryPreference() {
        let fixture = Fixture()
        let model = fixture.viewModel
        model.lowBatteryThreshold = 25
        model.pauseOnBatteryPower = true
        #expect(model.pauseOnLowBattery)
        #expect(model.lowBatteryThresholdOptions.contains(25))
        model.pauseOnBatteryPower = false
        model.pauseOnLowBattery = false
        #expect(fixture.env.store.stored.automation.lowBatteryThreshold == 25)
        model.pauseOnLowBattery = true
        #expect(model.lowBatteryThreshold == 25)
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
        #expect(fixture.viewModel.isRecordingShortcut)
        #expect(!fixture.viewModel.isShortcutUnavailable)

        fixture.viewModel.shortcutRecordingDidChange(isRecording: false)
        #expect(fixture.shortcuts.activeShortcut == .default)
        #expect(!fixture.viewModel.isRecordingShortcut)
    }

    @Test func recordingConflictRestoresPreviousShortcutAndClearSurvivesCleanup() throws {
        let fixture = Fixture()
        let model = fixture.viewModel
        model.restoreDefaultShortcut()
        model.shortcutRecordingDidChange(isRecording: true)
        fixture.shortcuts.failure = .alreadyInUse
        model.setShortcut(try GlobalShortcut(keyCode: 0, modifiers: .command, keyLabel: "A"))
        #expect(model.shortcutError != nil)
        fixture.shortcuts.failure = nil
        model.shortcutRecordingDidChange(isRecording: false)
        #expect(fixture.shortcuts.activeShortcut == .default)

        model.shortcutRecordingDidChange(isRecording: true)
        model.setShortcut(nil)
        model.shortcutRecordingDidChange(isRecording: false)
        #expect(fixture.shortcuts.activeShortcut == nil)
        #expect(model.shortcut == nil)
        #expect(!model.isDefaultShortcut)
        #expect(model.shortcutError == nil)
    }

    @Test func appearanceChangesPersist() {
        let fixture = Fixture()
        #expect(fixture.viewModel.menuBarPreviewText == nil)
        fixture.viewModel.menuBarCountdown = .nextMovement
        #expect(fixture.viewModel.menuBarPreviewText == "0:42")
        fixture.viewModel.theme = .dark
        fixture.viewModel.menuBarIcon = .mouse
        fixture.viewModel.menuBarCountdown = .sessionRemaining
        #expect(fixture.viewModel.menuBarPreviewText == "24:18")
        #expect(fixture.env.store.stored.appearance == AppearancePreferences(theme: .dark, menuBarIcon: .mouse, menuBarCountdown: .sessionRemaining))
    }

    @Test func theLowBatteryRuleStepsAsideForBatteryPowerAndKeepsItsThreshold() {
        let fixture = Fixture()
        let model = fixture.viewModel
        #expect(model.showsLowBatteryRule)
        #expect(model.showsLowBatteryThreshold)

        model.pauseOnLowBattery = false
        #expect(model.showsLowBatteryRule)
        #expect(!model.showsLowBatteryThreshold)

        model.pauseOnLowBattery = true
        model.lowBatteryThreshold = 30
        model.pauseOnBatteryPower = true
        #expect(!model.showsLowBatteryRule)
        #expect(!model.showsLowBatteryThreshold)
        #expect(fixture.env.store.stored.automation.lowBatteryThreshold == 30)
        #expect(fixture.env.store.stored.automation.pauseOnLowBattery)
    }

    @Test func notesExplainWhatAppliesNow() {
        let fixture = Fixture()
        let model = fixture.viewModel
        #expect(model.movementNote == nil)
        #expect(model.modeNote == ActivityMode.both.effect)

        fixture.env.engine.start()
        #expect(model.movementNote?.contains("right away") == true)
        #expect(model.modeNote.hasPrefix("Stop the session"))
        fixture.env.engine.stop()

        model.mode = .keepAwake
        #expect(model.movementNote?.contains("Awake doesn’t move") == true)
    }

    @Test func subtleShowsOnePointWhileKeepingTheDistance() {
        let model = Fixture().viewModel
        model.style = .circular
        model.distance = 40
        #expect(model.travelLabel == "40 pt")
        model.style = .subtle
        #expect(model.travelLabel == "1 pt")
        #expect(model.distancePoints == 40)
    }

    @Test func intervalMenuNamesThePresetOrCustom() {
        let model = Fixture().viewModel
        #expect(model.intervalMenuTitle == "1 minute")
        model.intervalChoice = .custom
        #expect(model.intervalMenuTitle == "Custom")
    }

    @Test func oneKeepAwakeOptionIsLockedWhileTheOtherIsOff() {
        let model = Fixture().viewModel
        #expect(model.isSleepOptionLocked)
        model.preventDisplaySleep = true
        #expect(!model.isSleepOptionLocked)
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
