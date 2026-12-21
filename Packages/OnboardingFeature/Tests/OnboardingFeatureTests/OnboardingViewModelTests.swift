import NudgeCore
import NudgeTestSupport
@testable import OnboardingFeature
import Testing

@Suite("Onboarding")
@MainActor
struct OnboardingViewModelTests {
    @MainActor
    private final class Recorder {
        var finishCount = 0
        var grantedCount = 0
    }

    @MainActor
    private struct Fixture {
        let clock = ManualClock()
        let permissions = MockPermissions()
        let shortcuts = MockShortcutRegistrar()
        let recorder = Recorder()
        let usage = MockUsageRecorder()
        let viewModel: OnboardingViewModel

        var finishCount: Int { recorder.finishCount }
        var grantedCount: Int { recorder.grantedCount }

        init(trusted: Bool = false) {
            permissions.isTrusted = trusted
            let recorder = recorder
            viewModel = OnboardingViewModel(permissions: permissions, shortcuts: shortcuts, clock: clock, usage: usage) {
                recorder.finishCount += 1
            }
            viewModel.onPermissionGranted = { recorder.grantedCount += 1 }
        }

        func settle() async {
            for _ in 0..<20 { await Task.yield() }
        }
    }

    @Test func readyIllustrationUsesTheChosenStyle() {
        let model = OnboardingViewModel(
            permissions: MockPermissions(),
            shortcuts: MockShortcutRegistrar(),
            clock: ManualClock(),
            iconStyle: { .mouse },
            onFinish: {}
        )
        #expect(model.menuBarIcon == .mouse)
        #expect(Fixture().viewModel.menuBarIcon == AppearancePreferences.default.menuBarIcon)
    }

    @Test func eachVisibleStepIsReportedOnce() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        viewModel.advance()
        #expect(fixture.usage.screens.isEmpty)

        viewModel.setVisible(true)
        viewModel.setVisible(true)
        viewModel.goBack()
        #expect(fixture.usage.screens == [.onboardingPermission, .onboardingWelcome])
    }

    @Test func walksThroughEveryStep() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        #expect(viewModel.step == .welcome)
        #expect(!viewModel.canGoBack)
        viewModel.advance()
        #expect(viewModel.step == .permission)
        viewModel.goBack()
        #expect(viewModel.step == .welcome)
        viewModel.advance()
        viewModel.advance()
        #expect(viewModel.step == .ready)
        viewModel.advance()
        #expect(fixture.finishCount == 1)
    }

    @Test func pollsOnlyOnTheVisiblePermissionStep() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        viewModel.setVisible(true)
        #expect(!viewModel.isPolling)
        viewModel.advance()
        #expect(viewModel.isPolling)
        viewModel.setVisible(false)
        #expect(!viewModel.isPolling)
        viewModel.setVisible(true)
        viewModel.advance()
        #expect(!viewModel.isPolling)
    }

    @Test func detectsGrantedAccessAndStopsPolling() async {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        viewModel.setVisible(true)
        viewModel.advance()
        await fixture.settle()

        fixture.permissions.isTrusted = true
        fixture.clock.advance(by: .seconds(1))
        await fixture.settle()

        #expect(viewModel.isPermissionGranted)
        #expect(!viewModel.isPolling)
        #expect(fixture.grantedCount == 1)
    }

    @Test func alreadyTrustedNeedsNoPolling() {
        let fixture = Fixture(trusted: true)
        let viewModel = fixture.viewModel
        viewModel.setVisible(true)
        viewModel.advance()
        #expect(viewModel.isPermissionGranted)
        #expect(!viewModel.isPolling)
    }

    @Test func requestingAccessOpensSystemSettings() {
        let fixture = Fixture()
        fixture.viewModel.requestAccess()
        #expect(fixture.permissions.requestCount == 1)
        #expect(fixture.permissions.openSettingsCount == 1)
    }

    @Test func finishingStopsPolling() {
        let fixture = Fixture()
        let viewModel = fixture.viewModel
        viewModel.setVisible(true)
        viewModel.advance()
        viewModel.finish()
        #expect(!viewModel.isPolling)
        #expect(fixture.finishCount == 1)
    }

    @Test func showsTheRegisteredShortcut() throws {
        let fixture = Fixture()
        #expect(fixture.viewModel.shortcutText == nil)
        try fixture.shortcuts.register(.default)
        #expect(fixture.viewModel.shortcutText == "⌃⌥⌘N")
    }
}
