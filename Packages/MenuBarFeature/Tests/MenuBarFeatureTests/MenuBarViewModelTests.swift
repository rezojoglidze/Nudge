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

        init(preferences: NudgePreferences = .default) {
            env = TestEnvironment(preferences: preferences)
            shortcuts = MockShortcutRegistrar()
            let counter = Counter()
            quitCounter = counter
            viewModel = MenuBarViewModel(
                engine: env.engine,
                preferences: env.preferences,
                permissions: env.permissions,
                shortcuts: shortcuts,
                onQuit: { counter.value += 1 }
            )
        }
    }

    @MainActor
    final class Counter {
        var value = 0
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

        for _ in 0..<200 { fixture.viewModel.decrementCustomInterval() }
        #expect(fixture.env.preferences.configuration.movement.interval.seconds == MovementInterval.range.lowerBound)
    }

    @Test func nonPresetIntervalsShowAsCustom() throws {
        var preferences = NudgePreferences.default
        preferences.configuration.movement.interval = try MovementInterval(seconds: 45)
        let fixture = Fixture(preferences: preferences)
        #expect(fixture.viewModel.intervalSelection == .custom)
        #expect(fixture.viewModel.customIntervalLabel == "45s")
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
        #expect(!fixture.viewModel.isSessionLocked)
        fixture.viewModel.performPrimaryAction()
        #expect(fixture.viewModel.isSessionLocked)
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
}
