import AppKit
import MenuBarFeature
import NudgeCore
import NudgeDesignSystem
import NudgeServices
import OnboardingFeature
import os
import SettingsFeature

/// The composition root: creates every service once, wires them into the engine and view models,
/// and connects app-wide reactions to preference changes. Nothing else constructs live services.
@MainActor
final class AppEnvironment {
    let menuBarViewModel: MenuBarViewModel
    let statusItemModel: StatusItemModel
    let settingsViewModel: SettingsViewModel

    private let clock: any SessionClock
    private let preferences: PreferencesController
    private let engine: SessionEngine
    private let permissions: any AccessibilityPermissionProviding
    private let shortcuts: any GlobalShortcutRegistering
    private let onboardingWindow = OnboardingWindowController()
    private let logger = Logger.nudge("App")

    init() {
        let clock = ContinuousSessionClock()
        let permissions = AccessibilityPermissionService()
        let shortcuts = CarbonShortcutService()
        let notifier = UserNotificationService()
        let preferences = PreferencesController(store: UserDefaultsPreferencesStore())
        let engine = SessionEngine(
            preferences: preferences,
            dependencies: SessionEngine.Dependencies(
                clock: clock,
                cursor: CursorMovementService(),
                activityMonitor: HIDActivityMonitor(),
                permissions: permissions,
                sleepPreventer: PowerAssertionService(),
                powerMonitor: PowerSourceMonitor(),
                systemEvents: WorkspaceEventMonitor(),
                notifier: notifier
            )
        )

        self.clock = clock
        self.permissions = permissions
        self.shortcuts = shortcuts
        self.preferences = preferences
        self.engine = engine
        let settingsViewModel = SettingsViewModel(
            preferences: preferences,
            engine: engine,
            launchAtLogin: LoginItemService(),
            shortcuts: shortcuts,
            permissions: permissions,
            notifier: notifier,
            appInfo: .fromMainBundle()
        )
        self.settingsViewModel = settingsViewModel
        menuBarViewModel = MenuBarViewModel(
            engine: engine,
            preferences: preferences,
            permissions: permissions,
            shortcuts: shortcuts,
            onQuit: { NSApplication.shared.terminate(nil) },
            onOpenSettings: { [weak settingsViewModel] destination in
                guard let settingsViewModel, let pane = Self.pane(for: destination) else { return }
                settingsViewModel.selectedPane = pane
            }
        )
        statusItemModel = StatusItemModel(engine: engine, preferences: preferences, clock: clock)
        preferences.onChange = { [weak self] old, new in
            self?.preferencesDidChange(from: old, to: new)
        }
    }

    func launch() {
        engine.startMonitoring()
        ThemeController.apply(preferences.preferences.appearance.theme)
        shortcuts.onTrigger = { [weak engine] in engine?.performPrimaryAction() }
        do {
            try shortcuts.register(preferences.preferences.shortcut)
        } catch {
            logger.error("Global shortcut unavailable: \(String(describing: error), privacy: .public)")
        }
        if !preferences.preferences.hasCompletedOnboarding {
            showOnboarding()
        }
    }

    func terminate() {
        engine.shutdown()
        try? shortcuts.register(nil)
    }

    private func showOnboarding() {
        let viewModel = OnboardingViewModel(permissions: permissions, shortcuts: shortcuts, clock: clock) { [weak self] in
            self?.onboardingWindow.dismiss()
            self?.completeOnboarding()
        }
        onboardingWindow.show(viewModel: viewModel) { [weak self] in
            self?.completeOnboarding()
        }
    }

    /// `nil` keeps the pane Settings last showed.
    private static func pane(for destination: MenuBarViewModel.SettingsDestination) -> SettingsViewModel.Pane? {
        switch destination {
        case .lastViewed: nil
        case .shortcuts: .shortcuts
        case .about: .about
        }
    }

    private func completeOnboarding() {
        preferences.update { $0.hasCompletedOnboarding = true }
    }

    private func preferencesDidChange(from old: NudgePreferences, to new: NudgePreferences) {
        engine.preferencesDidChange(from: old, to: new)
        if old.appearance.theme != new.appearance.theme {
            ThemeController.apply(new.appearance.theme)
        }
    }
}

private extension AppInfo {
    static func fromMainBundle() -> AppInfo {
        let info = Bundle.main.infoDictionary ?? [:]
        return AppInfo(
            name: info["CFBundleDisplayName"] as? String ?? "Nudge",
            version: info["CFBundleShortVersionString"] as? String ?? "1.0",
            build: info["CFBundleVersion"] as? String ?? "1",
            copyright: info["NSHumanReadableCopyright"] as? String ?? ""
        )
    }
}
