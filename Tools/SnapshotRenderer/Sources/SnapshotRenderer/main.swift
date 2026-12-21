import AppKit
import MenuBarFeature
import NudgeCore
import NudgeDesignSystem
import NudgeTestSupport
import OnboardingFeature
import SettingsFeature
import SwiftUI

@MainActor
struct SnapshotRenderer {
    let output: URL

    /// Renders twice: once to let content that measures itself settle, then at its final size.
    func render(_ name: String, width: CGFloat? = nil, height: CGFloat? = nil, @ViewBuilder _ content: () -> some View) {
        for (suffix, appearanceName) in [("light", NSAppearance.Name.aqua), ("dark", NSAppearance.Name.darkAqua)] {
            let appearance = NSAppearance(named: appearanceName)
            let hosting = NSHostingView(rootView: content())
            hosting.appearance = appearance
            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 400, height: 400), styleMask: [.borderless], backing: .buffered, defer: false)
            window.appearance = appearance
            window.contentView = hosting
            for _ in 0..<2 {
                let fitting = hosting.fittingSize
                hosting.frame = CGRect(x: 0, y: 0, width: width ?? fitting.width, height: height ?? fitting.height)
                window.setContentSize(hosting.frame.size)
                hosting.layoutSubtreeIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.2))
            }
            guard let bitmap = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { continue }
            hosting.cacheDisplay(in: hosting.bounds, to: bitmap)
            let url = output.appendingPathComponent("\(name)-\(suffix).png")
            try? bitmap.representation(using: .png, properties: [:])?.write(to: url)
            print("\(url.lastPathComponent)  \(Int(hosting.frame.width))×\(Int(hosting.frame.height))")
        }
    }

    func menuBar(
        _ name: String,
        preferences: NudgePreferences = .returning,
        screenHeight: CGFloat? = nil,
        setUp: (TestEnvironment, MenuBarViewModel) async -> Void
    ) async {
        let env = TestEnvironment(preferences: preferences)
        let shortcuts = MockShortcutRegistrar()
        try? shortcuts.register(.default)
        let viewModel = MenuBarViewModel(engine: env.engine, preferences: env.preferences, permissions: env.permissions, shortcuts: shortcuts, onQuit: {})
        await setUp(env, viewModel)
        await env.settle()
        render("menubar-\(name)") { MenuBarView(viewModel: viewModel, screenHeight: screenHeight) }
    }

    func settings(
        _ pane: SettingsViewModel.Pane,
        variant: String? = nil,
        preferences: NudgePreferences = .default,
        setUp: (TestEnvironment, SettingsViewModel) -> Void = { _, _ in }
    ) {
        var preferences = preferences
        preferences.language = Localization.language
        let env = TestEnvironment(preferences: preferences)
        let shortcuts = MockShortcutRegistrar()
        try? shortcuts.register(preferences.shortcut)
        let viewModel = SettingsViewModel(
            preferences: env.preferences, engine: env.engine, launchAtLogin: MockLaunchAtLogin(), shortcuts: shortcuts,
            permissions: env.permissions, notifier: env.notifier,
            appInfo: AppInfo(name: "Nudge", version: "1.0", build: "1", copyright: "© 2026 Rezo Joglidze"),
            analyticsPolicy: AnalyticsPolicy(requiresExplicitConsent: false)
        )
        viewModel.selectedPane = pane
        setUp(env, viewModel)
        render("settings-\(pane.rawValue)\(variant.map { "-\($0)" } ?? "")") { SettingsView(viewModel: viewModel) }
    }

    func onboarding(step: Int, granted: Bool = false) {
        let permissions = MockPermissions()
        permissions.isTrusted = granted
        let shortcuts = MockShortcutRegistrar()
        try? shortcuts.register(.default)
        let viewModel = OnboardingViewModel(permissions: permissions, shortcuts: shortcuts, clock: ManualClock(), onFinish: {})
        for _ in 0..<step { viewModel.advance() }
        render("onboarding-\(step)\(granted ? "-granted" : "")") { OnboardingView(viewModel: viewModel) }
    }
}

/// Every design-system component in one place, in both appearances.
struct DesignSystemGallery: View {
    @State private var mode = ActivityMode.moveCursor
    @State private var style = MovementStyle.circular
    @State private var countdown = MenuBarCountdown.nextMovement
    @State private var isOn = true

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            SectionHeader("Status")
            HStack(spacing: Spacing.medium) {
                StatusIndicator(title: "Running", tone: .active)
                StatusIndicator(title: "Waiting", tone: .calm)
                StatusIndicator(title: "Paused", tone: .caution)
                StatusIndicator(title: "Error", tone: .critical)
            }
            SectionHeader("Selection")
            ModePicker(selection: $mode)
            MovementStylePicker(selection: $style)
            SegmentedPicker("Countdown", options: MenuBarCountdown.allCases, selection: $countdown, text: \.title)
            SectionHeader("Orbit")
            OrbitCard(style: .horizontal, distance: 40) {
                OrbitCaption(style: .horizontal, distanceLabel: "40 pt") { OrbitLinkLabel("Edit path", systemImage: "chevron.right") }
            }
            HStack(spacing: Spacing.large) {
                CountdownRing(progress: 0.7, tint: Palette.accent) { Image(systemName: "cursorarrow").foregroundStyle(Palette.accent) }
                CountdownRing(progress: 0, tint: Palette.calm) { Image(systemName: "moon").foregroundStyle(Palette.calm) }
            }
            SectionHeader("Buttons")
            HStack(spacing: Spacing.small) {
                Button {} label: { Label("Pause", systemImage: "pause.fill") }.primaryActionStyle()
                Button(role: .destructive) {} label: { Label("Stop", systemImage: "stop.fill") }.secondaryActionStyle()
            }
            HStack(spacing: Spacing.small) {
                Button("Change…") {}.buttonStyle(MicroButtonStyle())
                Button("Edit interval") {}.buttonStyle(TextActionButtonStyle())
                Button {} label: { Image(systemName: "gearshape") }.buttonStyle(ToolButtonStyle())
                KeycapLabel("⌃⌥⌘N")
            }
            KeycapHero("⌃⌥⌘N").frame(maxWidth: .infinity)
            SectionHeader("Rows")
            Panel {
                ToggleRow("Only when idle", detail: "Wait while you use the keyboard, mouse or trackpad.", isOn: $isOn)
                PanelDivider()
                PanelRow("Start after") { ValueMenu("Start after", value: "1 minute") { Button("1 minute") {} } }
            }
            Callout(.warning, title: "Pointer access needed", message: "Allow Accessibility to move the pointer.", systemImage: "hand.raised.fill") {
                Button("Use Awake instead") {}.buttonStyle(TextActionButtonStyle())
            }
        }
        .padding(Metrics.panelInset)
        .frame(width: Metrics.popoverWidth)
        .background(Palette.canvasGradient)
        .foregroundStyle(Palette.primaryText)
        .tint(Palette.accent)
    }
}

extension NudgePreferences {
    /// Someone who has seen the one-time menu bar tip, as in every panel render but the first-run one.
    static var returning: NudgePreferences {
        var preferences = NudgePreferences.default
        preferences.hasCompletedOnboarding = true
        preferences.hasSeenMenuBarTip = true
        return preferences
    }
}

@MainActor
func run() async {
    let arguments = CommandLine.arguments
    let output = URL(fileURLWithPath: arguments.count > 1 ? arguments[1] : FileManager.default.currentDirectoryPath, isDirectory: true)
    try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    NSApplication.shared.setActivationPolicy(.prohibited)
    if arguments.count > 2, let icon = NSImage(contentsOfFile: arguments[2]) {
        NSApplication.shared.applicationIconImage = icon
    }
    if arguments.count > 3, let language = AppLanguage(rawValue: arguments[3]) {
        Localization.language = language
    }
    let renderer = SnapshotRenderer(output: output)

    renderer.render("design-system") { DesignSystemGallery() }

    var moveCircle = NudgePreferences.returning
    moveCircle.configuration.mode = .moveCursor
    moveCircle.configuration.movement.style = .circular
    moveCircle.configuration.movement.distance = .clamped(points: 64)
    moveCircle.configuration.movement.interval = .clamped(seconds: 5)

    await renderer.menuBar("first-run", preferences: .default) { _, _ in }
    await renderer.menuBar("ready") { _, _ in }
    await renderer.menuBar("ready-move", preferences: moveCircle) { _, _ in }
    await renderer.menuBar("ready-editing", preferences: moveCircle) { _, viewModel in viewModel.toggleEditingPath() }
    await renderer.menuBar("ready-editing-subtle") { _, viewModel in viewModel.toggleEditingPath() }
    await renderer.menuBar("compact-screen", preferences: moveCircle, screenHeight: 640) { env, viewModel in
        env.permissions.isTrusted = false
        viewModel.setPresented(true)
        viewModel.toggleEditingPath()
        viewModel.editCustomInterval()
    }
    await renderer.menuBar("ready-custom-interval", preferences: moveCircle) { _, viewModel in viewModel.editCustomInterval() }
    await renderer.menuBar("ready-custom-duration", preferences: moveCircle) { _, viewModel in
        viewModel.intervalSelection = .preset(MovementInterval.presets[1])
        viewModel.durationSelection = .custom
    }
    await renderer.menuBar("ready-until-time") { _, viewModel in viewModel.durationSelection = .untilTime }
    await renderer.menuBar("ready-awake") { _, viewModel in viewModel.mode = .keepAwake }
    await renderer.menuBar("ready-no-idle", preferences: moveCircle) { _, viewModel in viewModel.onlyWhenIdle = false }
    await renderer.menuBar("permission", preferences: moveCircle) { env, _ in
        env.permissions.isTrusted = false
        env.engine.start()
    }
    await renderer.menuBar("failed") { env, _ in
        env.sleepPreventer.failure = SleepPreventionError(code: -1)
        env.engine.start()
    }
    await renderer.menuBar("running", preferences: moveCircle) { env, _ in
        env.engine.start()
        env.clock.advance(by: .seconds(2))
    }
    await renderer.menuBar("running-bounded") { env, viewModel in
        viewModel.durationSelection = .preset(SessionLength.presets[2])
        viewModel.style = .circular
        env.engine.start()
        env.clock.advance(by: .seconds(1_330))
    }
    await renderer.menuBar("running-awake") { env, viewModel in
        viewModel.mode = .keepAwake
        env.engine.start()
        env.clock.advance(by: .seconds(754))
    }
    await renderer.menuBar("running-adjust", preferences: moveCircle) { env, viewModel in
        env.engine.start()
        viewModel.toggleAdjustingSession()
    }
    await renderer.menuBar("waiting") { env, _ in
        env.engine.start()
        env.clock.advance(by: .seconds(30))
        env.activity.simulateInput()
        env.clock.advance(by: .seconds(30))
        await env.settle()
    }
    await renderer.menuBar("paused") { env, _ in
        env.engine.start()
        env.clock.advance(by: .seconds(25))
        env.engine.pause()
    }
    await renderer.menuBar("paused-locked") { env, _ in
        env.engine.start()
        env.clock.advance(by: .seconds(25))
        env.systemEvents.send(.screenLocked)
    }
    await renderer.menuBar("paused-battery") { env, _ in
        env.engine.start()
        env.clock.advance(by: .seconds(25))
        env.power.simulate(PowerStatus(hasBattery: true, isOnBatteryPower: true, batteryLevel: 12))
    }
    await renderer.menuBar("revoked") { env, _ in
        env.engine.start()
        env.permissions.isTrusted = false
        env.clock.advance(by: .seconds(60))
        await env.settle()
    }
    var oneMinute = NudgePreferences.returning
    oneMinute.configuration.duration = .length(.clamped(minutes: 1))
    await renderer.menuBar("completed", preferences: oneMinute) { env, _ in
        env.engine.start()
        await env.settle()
        env.clock.advance(by: .seconds(60))
    }

    for pane in SettingsViewModel.Pane.allCases {
        renderer.settings(pane, preferences: moveCircle)
    }
    renderer.settings(.general, variant: "denied") { env, viewModel in
        env.permissions.isTrusted = false
        viewModel.refresh()
    }
    renderer.settings(.movement, variant: "subtle-awake") { _, viewModel in
        viewModel.style = .subtle
        viewModel.mode = .keepAwake
    }
    renderer.settings(.movement, variant: "denied", preferences: moveCircle) { env, viewModel in
        env.permissions.isTrusted = false
        viewModel.refresh()
    }
    renderer.settings(.power, variant: "awake") { _, viewModel in viewModel.preventDisplaySleep = true }
    renderer.settings(.power, variant: "battery") { _, viewModel in viewModel.pauseOnBatteryPower = true }
    renderer.settings(.power, variant: "running") { env, _ in env.engine.start() }
    renderer.settings(.appearance, variant: "countdown") { _, viewModel in
        viewModel.menuBarCountdown = .nextMovement
        viewModel.theme = .dark
    }
    var noShortcut = NudgePreferences.default
    noShortcut.shortcut = nil
    renderer.settings(.shortcuts, variant: "none", preferences: noShortcut)
    var custom = NudgePreferences.default
    custom.shortcut = try? GlobalShortcut(keyCode: 38, modifiers: [.shift, .command], keyLabel: "J")
    renderer.settings(.shortcuts, variant: "custom", preferences: custom)

    renderer.onboarding(step: 0)
    renderer.onboarding(step: 1)
    renderer.onboarding(step: 1, granted: true)
    renderer.onboarding(step: 2)
}

await run()
