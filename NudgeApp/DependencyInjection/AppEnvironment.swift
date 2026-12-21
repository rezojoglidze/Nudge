import AppKit
import MenuBarFeature
import NudgeCloudServices
import NudgeCore
import NudgeDesignSystem
import NudgeServices
import OnboardingFeature
import os
import SettingsFeature

/// The composition root: creates every service once, wires them into the engine and view models,
/// and connects app-wide reactions to preference changes. Nothing else constructs live services.
///
/// It also owns the app's lifecycle in the menu bar: one status item for as long as the app runs, the
/// panel shown after first-run onboarding and whenever Nudge is opened again, and cleanup on Quit.
@MainActor
final class AppEnvironment {
    let settingsViewModel: SettingsViewModel

    private let menuBarViewModel: MenuBarViewModel
    private let statusItemModel: StatusItemModel
    private let instances = InstanceCoordinator(bundleIdentifier: Bundle.main.bundleIdentifier ?? "")
    private var panelController: MenuBarPanelController?
    private var activationWait: Task<Void, Never>?
    private var activationObserver: (any NSObjectProtocol)?

    /// How long a hand-over waits for activation before showing the panel anyway.
    private static let activationTimeout: Duration = .seconds(1)

    private let clock: any SessionClock
    private let preferences: PreferencesController
    private let engine: SessionEngine
    private let permissions: any AccessibilityPermissionProviding
    private let shortcuts: any GlobalShortcutRegistering
    /// `nil` in release builds without the Firebase configuration, which then don't show the switch.
    private let usage: UsageReporter?
    /// Created in `configureServices()`, which a copy that hands over to a running one never reaches.
    private var remoteSettings: (any RemoteSettingsProviding)?
    private let onboardingWindow = OnboardingWindowController()
    private let logger = Logger.nudge("App")

    /// Nudge Dev fetches on every launch, so a change in the console shows up at once.
    private static var remoteFetchInterval: TimeInterval {
        #if NUDGE_DEV
        0
        #else
        12 * 60 * 60
        #endif
    }

    init() {
        let clock = ContinuousSessionClock()
        let permissions = AccessibilityPermissionService()
        let shortcuts = CarbonShortcutService()
        let notifier = UserNotificationService()
        let loginItems = LoginItemService()
        let powerMonitor = PowerSourceMonitor()
        let preferences = PreferencesController(store: UserDefaultsPreferencesStore())
        Localization.language = preferences.preferences.language
        let engine = SessionEngine(
            preferences: preferences,
            dependencies: SessionEngine.Dependencies(
                clock: clock,
                cursor: CursorMovementService(),
                activityMonitor: HIDActivityMonitor(),
                permissions: permissions,
                sleepPreventer: PowerAssertionService(),
                powerMonitor: powerMonitor,
                systemEvents: WorkspaceEventMonitor(),
                notifier: notifier
            )
        )

        self.clock = clock
        self.permissions = permissions
        self.shortcuts = shortcuts
        self.preferences = preferences
        self.engine = engine
        let analyticsPolicy = AnalyticsPolicy(regionCode: Locale.current.region?.identifier)
        let usage = Self.makeAnalytics().map { analytics in
            UsageReporter(
                analytics: analytics,
                policy: analyticsPolicy,
                store: UserDefaultsUsageStateStore(),
                clock: clock,
                preferences: preferences,
                launchAtLogin: loginItems,
                context: { Self.analyticsContext(hasBattery: powerMonitor.currentStatus.hasBattery) }
            )
        }
        self.usage = usage
        engine.onLifecycleEvent = { [weak usage] event in usage?.handle(event) }
        let settingsViewModel = SettingsViewModel(
            preferences: preferences,
            engine: engine,
            launchAtLogin: loginItems,
            shortcuts: shortcuts,
            permissions: permissions,
            notifier: notifier,
            appInfo: .fromMainBundle(),
            analyticsPolicy: usage == nil ? nil : analyticsPolicy,
            usage: usage
        )
        self.settingsViewModel = settingsViewModel
        menuBarViewModel = MenuBarViewModel(
            engine: engine,
            preferences: preferences,
            permissions: permissions,
            shortcuts: shortcuts,
            onQuit: { NSApplication.shared.terminate(nil) },
            onOpenSettings: { [weak settingsViewModel] destination in
                guard let settingsViewModel else { return }
                if let pane = Self.pane(for: destination) {
                    settingsViewModel.selectedPane = pane
                }
                settingsViewModel.bringToFront()
            },
            usage: usage
        )
        statusItemModel = StatusItemModel(engine: engine, preferences: preferences, clock: clock)
        preferences.onChange = { [weak self] old, new in
            self?.preferencesDidChange(from: old, to: new)
        }
    }

    /// Another copy of Nudge was already running when this one launched.
    var isAnotherCopyRunning: Bool { instances.runningCopy() != nil }

    func showPanelInRunningCopy() {
        instances.requestPanelFromRunningCopy()
    }

    /// Firebase checks for its configuration when launching finishes, before the app delegate hears about
    /// it, so this runs from `applicationWillFinishLaunching`. It only reads the plist.
    func configureServices() {
        remoteSettings = FirebaseRemoteSettingsService.fromMainBundle(minimumFetchInterval: Self.remoteFetchInterval)
        #if DEBUG && !NUDGE_DEV
        FirebaseAnalyticsService.keepCollectionOff()
        #endif
    }

    func launch() {
        startUsageReporting()
        panelController = MenuBarPanelController(viewModel: menuBarViewModel, statusModel: statusItemModel)
        instances.handlePanelRequests { [weak self] in self?.reopenFromAnotherCopy() }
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

    /// Nudge was opened again: finish the welcome flow if it's still open, otherwise show the panel.
    func reopen() {
        if onboardingWindow.isShowing {
            onboardingWindow.bringToFront()
        } else {
            panelController?.showPanel()
        }
    }

    /// A second copy handed over. It granted activation, so take it first: a panel shown while that
    /// copy is still active would lose focus to it and close.
    private func reopenFromAnotherCopy() {
        guard !NSApplication.shared.isActive else {
            reopen()
            return
        }
        cancelActivationWait()
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.finishActivationWait() }
        }
        activationWait = Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.activationTimeout)
            guard !Task.isCancelled else { return }
            self?.finishActivationWait()
        }
        NSApplication.shared.activate()
    }

    private func finishActivationWait() {
        cancelActivationWait()
        reopen()
    }

    private func cancelActivationWait() {
        activationWait?.cancel()
        activationWait = nil
        if let activationObserver {
            NotificationCenter.default.removeObserver(activationObserver)
        }
        activationObserver = nil
    }

    /// Quit: stop every timer, release power assertions, unregister the shortcut and remove the icon.
    func terminate() {
        cancelActivationWait()
        engine.shutdown()
        try? shortcuts.register(nil)
        instances.stopHandlingPanelRequests()
        panelController?.invalidate()
    }

    /// Every event shows in the Xcode console. Nudge Dev, in any configuration, and release builds of Nudge
    /// also hand them to Firebase: Nudge Dev reports to its own Firebase app, so the release app's data stays
    /// clean. Debug builds of Nudge, previews and tests only log them.
    private static func makeAnalytics() -> (any AnalyticsTracking)? {
        #if DEBUG && !NUDGE_DEV
        LoggingAnalyticsService()
        #else
        FirebaseAnalyticsService.fromMainBundle().map { LoggingAnalyticsService(forwardingTo: $0) }
        #endif
    }

    /// Remote settings apply their stored values at once and update in the background; statistics follow
    /// them, the regional policy and the person's choice.
    private func startUsageReporting() {
        remoteSettings?.start { [weak self] _ in self?.updateUsageReporting() }
        updateUsageReporting()
    }

    private func updateUsageReporting() {
        usage?.apply(consent: preferences.preferences.analyticsConsent, remote: remoteSettings?.current ?? .defaults)
    }

    /// Added to every event: what Firebase doesn't record itself. It already has the app and macOS versions,
    /// the Mac's language and country, and Nudge and Nudge Dev report to separate Firebase apps.
    private static func analyticsContext(hasBattery: Bool) -> [String: AnalyticsValue] {
        [
            "app_language": .string(Localization.language.rawValue),
            "is_laptop": .bool(hasBattery),
            "arch": .string(architecture),
        ]
    }

    private static var architecture: String {
        #if arch(arm64)
        "arm64"
        #else
        "x86_64"
        #endif
    }

    private func showOnboarding() {
        let viewModel = OnboardingViewModel(
            permissions: permissions,
            shortcuts: shortcuts,
            clock: clock,
            iconStyle: { [preferences] in preferences.preferences.appearance.menuBarIcon },
            usage: usage
        ) { [weak self] in
            self?.onboardingWindow.dismiss()
            self?.completeOnboarding(finishedAllSteps: true)
        }
        onboardingWindow.show(viewModel: viewModel) { [weak self] in
            self?.completeOnboarding(finishedAllSteps: false)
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

    /// The first time through, open the panel so it's clear where Nudge lives.
    private func completeOnboarding(finishedAllSteps: Bool) {
        preferences.update { $0.hasCompletedOnboarding = true }
        usage?.onboardingCompleted(accessibilityGranted: permissions.isTrusted, finishedAllSteps: finishedAllSteps)
        Task { @MainActor [weak self] in self?.panelController?.showPanel() }
    }

    private func preferencesDidChange(from old: NudgePreferences, to new: NudgePreferences) {
        engine.preferencesDidChange(from: old, to: new)
        if old.analyticsConsent != new.analyticsConsent {
            updateUsageReporting()
        }
        usage?.preferencesChanged(from: old, to: new)
        if old.language != new.language {
            Localization.language = new.language
        }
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
