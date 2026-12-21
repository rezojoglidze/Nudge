import Foundation
@testable import MenuBarFeature
import NudgeCore
import NudgeTestSupport
import Testing

@Suite("Menu bar view model")
@MainActor
struct MenuBarViewModelTests {
    @MainActor
    private struct Fixture {
        let env: TestEnvironment
        let shortcuts: MockShortcutRegistrar
        let viewModel: MenuBarViewModel
        var quitCount: Int { quitCounter.value }
        let quitCounter: Counter

        let destinations: Destinations
        let usage = MockUsageRecorder()

        init(preferences: NudgePreferences = .default) {
            env = TestEnvironment(preferences: preferences)
            shortcuts = MockShortcutRegistrar()
            let counter = Counter()
            let destinations = Destinations()
            quitCounter = counter
            self.destinations = destinations
            viewModel = MenuBarViewModel(
                engine: env.engine,
                preferences: env.preferences,
                permissions: env.permissions,
                shortcuts: shortcuts,
                onQuit: { counter.value += 1 },
                onOpenSettings: { destinations.opened.append($0) },
                usage: usage
            )
        }
    }

    @Test func thePanelReportsWhatItShowsOncePerChange() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        viewModel.recordScreen()
        #expect(fixture.usage.screens.isEmpty)

        viewModel.setPresented(true)
        viewModel.recordScreen()
        #expect(fixture.usage.screens == [.panelSetup])

        fixture.env.engine.start()
        viewModel.recordScreen()
        #expect(fixture.usage.screens == [.panelSetup, .panelSession])

        viewModel.setPresented(false)
        viewModel.setPresented(true)
        #expect(fixture.usage.screens == [.panelSetup, .panelSession, .panelSession])
    }

    @MainActor
    final class Counter {
        var value = 0
    }

    @MainActor
    final class Destinations {
        var opened: [MenuBarViewModel.SettingsDestination] = []
    }

    private static func moveCircle() -> NudgePreferences {
        var preferences = NudgePreferences.default
        preferences.configuration.mode = .moveCursor
        preferences.configuration.movement.style = .circular
        preferences.configuration.movement.distance = .clamped(points: 64)
        return preferences
    }

    @Test func primaryActionFollowsThePhase() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        #expect(viewModel.primaryAction == .start)
        viewModel.performPrimaryAction()
        #expect(viewModel.primaryAction == .pause)
        viewModel.performPrimaryAction()
        #expect(viewModel.primaryAction == .resume)
        viewModel.stop()
        #expect(viewModel.primaryAction == .start)
    }

    @Test func displayedDeadlinePrefersASessionThatEndsFirst() {
        let endingFirst = SessionTiming(
            activeTime: .zero, untilNextMovement: .seconds(50), movementInterval: .seconds(60),
            sessionRemaining: .seconds(10), sessionLength: .seconds(60), sessionEndDate: nil
        )
        let endingTogether = SessionTiming(
            activeTime: .zero, untilNextMovement: .seconds(10), movementInterval: .seconds(60),
            sessionRemaining: .seconds(10), sessionLength: .seconds(60), sessionEndDate: nil
        )
        #expect(MenuBarViewModel.displayedDeadline(endingFirst) == .seconds(10))
        #expect(MenuBarViewModel.displayedDeadline(endingTogether) == .seconds(10))
    }

    @Test func awakeRemainsAvailableWhenPointerAccessIsMissing() {
        let fixture = Fixture()
        fixture.env.permissions.isTrusted = false
        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.primaryAction == .grantAccess)

        fixture.viewModel.mode = .keepAwake

        #expect(fixture.viewModel.phase == .ready)
        #expect(fixture.viewModel.primaryAction == .start)
        #expect(fixture.env.preferences.configuration.movement.interval == .default)
        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.phase == .running)
        #expect(!fixture.viewModel.movementControlsEnabled)
        #expect(fixture.viewModel.showsSleepControls)
    }

    @Test func missingPermissionOffersToGrantAccess() {
        let fixture = Fixture()
        fixture.env.permissions.isTrusted = false
        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.primaryAction == .grantAccess)

        fixture.viewModel.performPrimaryAction()

        #expect(fixture.env.permissions.requestCount == 1)
        #expect(fixture.env.permissions.openSettingsCount == 1)
    }

    @Test func choosingAPresetIntervalUpdatesTheConfiguration() {
        let fixture = Fixture()
        fixture.viewModel.intervalSelection = .preset(MovementInterval.presets[0])
        #expect(fixture.env.preferences.configuration.movement.interval.seconds == 15)
        #expect(fixture.viewModel.intervalSelection == .preset(MovementInterval.presets[0]))
    }

    @Test func customIntervalStepsAdaptAndStayInRange() {
        let fixture = Fixture()
        fixture.viewModel.intervalSelection = .custom
        #expect(fixture.viewModel.intervalSelection == .custom)

        fixture.viewModel.incrementCustomInterval()
        #expect(fixture.env.preferences.configuration.movement.interval.seconds == 75)
        #expect(fixture.viewModel.intervalValueLabel == "1 min 15 sec")

        for _ in 0..<200 { fixture.viewModel.decrementCustomInterval() }
        #expect(fixture.env.preferences.configuration.movement.interval.seconds == MovementInterval.range.lowerBound)
    }

    @Test func nonPresetIntervalsShowAsCustom() throws {
        var preferences = NudgePreferences.default
        preferences.configuration.movement.interval = try MovementInterval(seconds: 45)
        let fixture = Fixture(preferences: preferences)
        #expect(fixture.viewModel.intervalSelection == .custom)
        #expect(fixture.viewModel.intervalValueLabel == "45 sec")
    }

    @Test func durationOptionsMapToSessionDurations() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel

        viewModel.durationSelection = .preset(SessionLength.presets[2])
        #expect(fixture.env.preferences.configuration.duration == .length(SessionLength.presets[2]))

        viewModel.durationSelection = .custom
        #expect(viewModel.durationSelection == .custom)
        viewModel.incrementCustomDuration()
        #expect(fixture.env.preferences.configuration.duration == .length(.clamped(minutes: 75)))

        viewModel.durationSelection = .untilTime
        guard case .until = fixture.env.preferences.configuration.duration else {
            Issue.record("Expected an until-time duration")
            return
        }

        viewModel.durationSelection = .indefinite
        #expect(fixture.env.preferences.configuration.duration == .indefinite)
    }

    @Test func modeAndDurationLockDuringASession() {
        let fixture = Fixture()
        #expect(fixture.viewModel.content == .setup)
        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.content == .live)
        #expect(fixture.viewModel.canStop)
    }

    @Test func movementControlsAreDisabledForKeepAwakeOnly() {
        let fixture = Fixture()
        fixture.viewModel.mode = .keepAwake
        #expect(!fixture.viewModel.movementControlsEnabled)
        #expect(!fixture.viewModel.distanceEnabled)
    }

    @Test func distanceIsDisabledForTheSubtleStyle() {
        let fixture = Fixture()
        fixture.viewModel.style = .subtle
        #expect(!fixture.viewModel.distanceEnabled)
        fixture.viewModel.style = .circular
        #expect(fixture.viewModel.distanceEnabled)
    }

    @Test func distanceIsRoundedAndClamped() {
        let fixture = Fixture()
        fixture.viewModel.distance = 12.6
        #expect(fixture.env.preferences.configuration.movement.distance.points == 13)
        fixture.viewModel.distance = 500
        #expect(fixture.env.preferences.configuration.movement.distance.points == MovementDistance.range.upperBound)
    }

    @Test func countdownTicksOnlyWhileVisibleAndRunning() {
        let fixture = Fixture()
        fixture.viewModel.performPrimaryAction()
        #expect(!fixture.viewModel.isCountdownLive)
        fixture.viewModel.setPresented(true)
        #expect(fixture.viewModel.isCountdownLive)
        fixture.viewModel.performPrimaryAction()
        #expect(!fixture.viewModel.isCountdownLive)
    }

    @Test func closingThePanelAcknowledgesCompletion() async {
        var preferences = NudgePreferences.default
        preferences.configuration.duration = .length(.clamped(minutes: 1))
        let fixture = Fixture(preferences: preferences)
        fixture.viewModel.setPresented(true)
        fixture.viewModel.performPrimaryAction()
        await fixture.env.settle()
        fixture.env.clock.advance(by: .seconds(60))
        await fixture.env.settle()
        #expect(fixture.viewModel.phase == .completed)

        fixture.viewModel.setPresented(false)

        #expect(fixture.viewModel.phase == .ready)
    }

    @Test func openingThePanelRefreshesPermission() {
        let fixture = Fixture()
        fixture.env.permissions.isTrusted = false
        fixture.viewModel.performPrimaryAction()
        fixture.env.permissions.isTrusted = true

        fixture.viewModel.setPresented(true)

        #expect(fixture.viewModel.phase == .ready)
    }

    @Test func shortcutTextReflectsTheRegisteredShortcut() throws {
        let fixture = Fixture()
        #expect(fixture.viewModel.shortcutText == nil)
        try fixture.shortcuts.register(.default)
        #expect(fixture.viewModel.shortcutText == "⌃⌥⌘N")
    }

    @Test func previewWithoutPermissionAsksForAccess() async {
        let fixture = Fixture()
        fixture.env.permissions.isTrusted = false
        await fixture.viewModel.previewMovement()
        #expect(fixture.env.permissions.requestCount == 1)
    }

    @Test func quitIsForwarded() {
        let fixture = Fixture()
        fixture.viewModel.quit()
        #expect(fixture.quitCount == 1)
    }

    @Test func contentFollowsTheSessionFromSetupToCompletion() async {
        var preferences = NudgePreferences.default
        preferences.configuration.duration = .length(.clamped(minutes: 1))
        let fixture = Fixture(preferences: preferences)
        #expect(fixture.viewModel.content == .setup)
        #expect(fixture.viewModel.headerStatus == nil)

        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.content == .live)
        #expect(fixture.viewModel.headerStatus?.title == "Running")

        await fixture.env.settle()
        fixture.env.clock.advance(by: .seconds(60))
        await fixture.env.settle()
        #expect(fixture.viewModel.content == .completed)
        #expect(fixture.viewModel.primaryAction == .startAgain)
        #expect(fixture.viewModel.completionSummary.contains("Active for"))

        fixture.viewModel.acknowledgeCompletion()
        #expect(fixture.viewModel.content == .setup)
    }

    @Test func missingAccessIsExplainedBeforeStartingAndAwakeIsOffered() {
        let fixture = Fixture(preferences: Self.moveCircle())
        fixture.env.permissions.isTrusted = false
        fixture.viewModel.setPresented(true)

        #expect(fixture.viewModel.needsAccess)
        #expect(fixture.viewModel.primaryAction == .grantAccess)
        #expect(fixture.viewModel.phase == .ready)

        fixture.viewModel.useAwake()

        #expect(fixture.viewModel.mode == .keepAwake)
        #expect(!fixture.viewModel.needsAccess)
        #expect(fixture.viewModel.primaryAction == .start)
        #expect(fixture.env.permissions.requestCount == 0)
    }

    @Test func revokedAccessDuringASessionStaysLive() async {
        let fixture = Fixture()
        fixture.viewModel.performPrimaryAction()
        fixture.env.permissions.isTrusted = false
        fixture.env.clock.advance(by: .seconds(60))
        await fixture.env.settle()

        #expect(fixture.viewModel.phase == .permissionRequired)
        #expect(fixture.viewModel.content == .live)
        #expect(fixture.viewModel.primaryAction == .grantAccess)
        #expect(fixture.viewModel.canStop)
        #expect(!fixture.viewModel.needsAccess)
    }

    @Test func choosingCustomOpensTheIntervalEditorAndPresetsHideIt() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        #expect(!viewModel.showsCustomIntervalEditor)
        #expect(!viewModel.showsEditIntervalLink)

        viewModel.intervalSelection = .custom
        #expect(viewModel.showsCustomIntervalEditor)

        viewModel.customIntervalText = "2"
        #expect(viewModel.intervalError != nil)
        viewModel.finishEditingInterval()
        #expect(viewModel.intervalError == nil)
        #expect(viewModel.showsEditIntervalLink)
        #expect(!viewModel.showsCustomIntervalEditor)

        viewModel.editCustomInterval()
        #expect(viewModel.showsCustomIntervalEditor)

        viewModel.intervalSelection = .preset(MovementInterval.presets[0])
        #expect(!viewModel.showsCustomIntervalEditor)
        #expect(!viewModel.showsEditIntervalLink)
        #expect(viewModel.intervalValueLabel == "15 sec")
    }

    @Test func changingModeClosesEditorsButKeepsHiddenValues() throws {
        let fixture = Fixture(preferences: Self.moveCircle())
        let viewModel = fixture.viewModel
        viewModel.toggleEditingPath()
        viewModel.intervalSelection = .custom
        viewModel.idleThreshold = try IdleThreshold(seconds: 120)
        viewModel.onlyWhenIdle = false
        #expect(viewModel.isEditingPath)

        viewModel.mode = .keepAwake
        #expect(!viewModel.isEditingPath)
        #expect(!viewModel.showsCustomIntervalEditor)
        #expect(!viewModel.movementControlsEnabled)

        viewModel.mode = .both
        viewModel.onlyWhenIdle = true
        #expect(viewModel.style == .circular)
        #expect(viewModel.idleThreshold.seconds == 120)
    }

    @Test func turningTheDisplayOffAlwaysLeavesTheMacAwake() {
        var preferences = NudgePreferences.default
        preferences.keepAwake = KeepAwakeOptions(preventSystemSleep: false, preventDisplaySleep: true)
        let fixture = Fixture(preferences: preferences)
        #expect(fixture.viewModel.keepsDisplayOn)

        fixture.viewModel.keepsDisplayOn = false

        let options = fixture.env.preferences.preferences.keepAwake
        #expect(options.preventSystemSleep)
        #expect(!options.preventDisplaySleep)
        #expect(fixture.viewModel.awakeDetail.contains("display can sleep"))

        fixture.viewModel.keepsDisplayOn = true
        #expect(fixture.env.preferences.preferences.keepAwake.preventDisplaySleep)
    }

    @Test func subtleReportsOnePointAndKeepsTheSavedDistance() {
        let fixture = Fixture(preferences: Self.moveCircle())
        let viewModel = fixture.viewModel
        #expect(viewModel.travelLabel == "64 pt")
        viewModel.style = .subtle
        #expect(viewModel.travelLabel == "1 pt")
        #expect(viewModel.distanceLabel == "64 pt")
        #expect(viewModel.movementSummary == "Subtle · 1 pt · every 1m")
    }

    @Test func failuresAreExplainedAndCanBeRetriedOrDismissed() {
        let fixture = Fixture()
        fixture.env.sleepPreventer.failure = SleepPreventionError(code: -1)
        fixture.viewModel.performPrimaryAction()

        #expect(fixture.viewModel.content == .setup)
        #expect(fixture.viewModel.failureMessage == SessionFailure.sleepPreventionUnavailable.message)
        #expect(fixture.viewModel.primaryAction == .retry)

        fixture.viewModel.dismissFailure()
        #expect(fixture.viewModel.failureMessage == nil)
        #expect(fixture.viewModel.phase == .ready)
    }

    @Test func pointerTestFailuresAreReportedUntilTheEditorCloses() async {
        let fixture = Fixture(preferences: Self.moveCircle())
        fixture.viewModel.toggleEditingPath()
        fixture.env.cursor.result = .interrupted

        await fixture.viewModel.previewMovement()
        #expect(fixture.viewModel.pointerTestMessage != nil)

        fixture.viewModel.toggleEditingPath()
        #expect(fixture.viewModel.pointerTestMessage == nil)

        fixture.env.cursor.result = .completed
        await fixture.viewModel.previewMovement()
        #expect(fixture.viewModel.pointerTestMessage == nil)
        #expect(fixture.env.cursor.moveCount == 2)
    }

    @Test func startShowsTheGlobalShortcutButLiveActionsDoNot() throws {
        let fixture = Fixture()
        try fixture.shortcuts.register(.default)
        #expect(fixture.viewModel.primaryShortcutHint == "⌃⌥⌘N")
        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.primaryShortcutHint == nil)
    }

    @Test func adjustingALiveSessionAndStoppingClosesTheEditors() {
        let fixture = Fixture()
        fixture.viewModel.performPrimaryAction()
        fixture.viewModel.toggleAdjustingSession()
        fixture.viewModel.intervalSelection = .custom
        #expect(fixture.viewModel.isAdjustingSession)

        fixture.viewModel.toggleAdjustingSession()
        #expect(!fixture.viewModel.showsCustomIntervalEditor)

        fixture.viewModel.toggleAdjustingSession()
        fixture.viewModel.stop()
        #expect(!fixture.viewModel.isAdjustingSession)
        #expect(fixture.viewModel.content == .setup)
    }

    @Test func settingsDestinationsAreForwarded() {
        let fixture = Fixture()
        fixture.viewModel.openSettings(.about)
        fixture.viewModel.openSettings(.shortcuts)
        #expect(fixture.destinations.opened == [.about, .shortcuts])
    }

    @Test func theMenuBarTipShowsOnceAndRetiresWhenItsPanelCloses() {
        let fixture = Fixture()
        #expect(fixture.viewModel.showsMenuBarTip)

        fixture.viewModel.setPresented(true)
        #expect(fixture.viewModel.showsMenuBarTip)
        fixture.viewModel.setPresented(false)

        #expect(!fixture.viewModel.showsMenuBarTip)
        #expect(fixture.env.store.stored.hasSeenMenuBarTip)
    }

    @Test func dismissingTheMenuBarTipPersistsIt() {
        let fixture = Fixture()
        fixture.viewModel.dismissMenuBarTip()
        #expect(!fixture.viewModel.showsMenuBarTip)
        #expect(fixture.env.store.stored.hasSeenMenuBarTip)
    }

    @Test func theMenuBarTipWaitsForSetupAndIsntSpentOnALiveSession() {
        let fixture = Fixture()
        fixture.viewModel.performPrimaryAction()
        #expect(!fixture.viewModel.showsMenuBarTip)

        fixture.viewModel.setPresented(true)
        fixture.viewModel.setPresented(false)
        #expect(!fixture.env.store.stored.hasSeenMenuBarTip)

        fixture.viewModel.stop()
        #expect(fixture.viewModel.showsMenuBarTip)
    }

    @Test func returningUsersNeverSeeTheMenuBarTip() {
        var preferences = NudgePreferences.default
        preferences.hasSeenMenuBarTip = true
        #expect(!Fixture(preferences: preferences).viewModel.showsMenuBarTip)
    }
}
