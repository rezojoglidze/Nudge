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

    func render(_ name: String, width: CGFloat? = nil, height: CGFloat? = nil, @ViewBuilder _ content: () -> some View) {
        for (suffix, appearanceName, background) in [
            ("light", NSAppearance.Name.aqua, NSColor(white: 0.965, alpha: 1)),
            ("dark", NSAppearance.Name.darkAqua, NSColor(white: 0.17, alpha: 1)),
        ] {
            let appearance = NSAppearance(named: appearanceName)
            let hosting = NSHostingView(rootView: content().background(Color(nsColor: background)))
            hosting.appearance = appearance
            let fitting = hosting.fittingSize
            hosting.frame = CGRect(x: 0, y: 0, width: width ?? fitting.width, height: height ?? fitting.height)
            let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.appearance = appearance
            window.contentView = hosting
            hosting.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.25))
            guard let bitmap = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { continue }
            hosting.cacheDisplay(in: hosting.bounds, to: bitmap)
            let url = output.appendingPathComponent("\(name)-\(suffix).png")
            try? bitmap.representation(using: .png, properties: [:])?.write(to: url)
            print("\(url.lastPathComponent)  \(Int(hosting.frame.width))×\(Int(hosting.frame.height))")
        }
    }

    func menuBar(_ name: String, preferences: NudgePreferences = .default, setUp: (TestEnvironment, MenuBarViewModel) async -> Void) async {
        let env = TestEnvironment(preferences: preferences)
        let shortcuts = MockShortcutRegistrar()
        try? shortcuts.register(.default)
        let viewModel = MenuBarViewModel(engine: env.engine, preferences: env.preferences, permissions: env.permissions, shortcuts: shortcuts, onQuit: {})
        await setUp(env, viewModel)
        await env.settle()
        render("menubar-\(name)") { MenuBarView(viewModel: viewModel) }
    }

    func settings(_ pane: SettingsViewModel.Pane) {
        let env = TestEnvironment()
        let shortcuts = MockShortcutRegistrar()
        try? shortcuts.register(.default)
        let viewModel = SettingsViewModel(
            preferences: env.preferences, engine: env.engine, launchAtLogin: MockLaunchAtLogin(), shortcuts: shortcuts,
            permissions: env.permissions, notifier: env.notifier,
            appInfo: AppInfo(name: "Nudge", version: "1.0", build: "1", copyright: "© 2026 Rezo Joglidze")
        )
        viewModel.selectedPane = pane
        render("settings-\(pane.rawValue)") { SettingsView(viewModel: viewModel) }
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


/// Every design-system component, including the pre-Liquid Glass button styles used on macOS 14 and 15.
struct DesignSystemGallery: View {
    @State private var segment = 1

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            SectionHeader("Status")
            HStack(spacing: Spacing.small) {
                StatusBadge(title: "Ready", tone: .neutral)
                StatusBadge(title: "Running", tone: .active)
                StatusBadge(title: "Waiting", tone: .calm)
                StatusBadge(title: "Paused", tone: .caution)
                StatusBadge(title: "Error", tone: .critical)
            }
            SectionHeader("Countdown ring")
            HStack(spacing: Spacing.large) {
                CountdownRing(progress: 0.7, tint: Palette.accent) { Image(systemName: "cursorarrow.motionlines").foregroundStyle(Palette.accent) }
                CountdownRing(progress: 0.35, tint: Palette.caution) { Image(systemName: "pause.fill").foregroundStyle(Palette.caution) }
                CountdownRing(progress: 0, tint: Palette.neutral) { Image(systemName: "cursorarrow").foregroundStyle(.secondary) }
            }
            SectionHeader("Segmented picker")
            SegmentedPicker("Sample", options: [0, 1, 2], selection: $segment) { ["Move", "Awake", "Both"][$0] }
            SectionHeader("Buttons (macOS 14–15 styles)")
            HStack(spacing: Spacing.small) {
                Button {} label: { Label("Start", systemImage: "play.fill").frame(maxWidth: .infinity) }
                    .buttonStyle(ProminentButtonStyle())
                Button {} label: { Image(systemName: "stop.fill") }
                    .buttonStyle(SoftIconButtonStyle())
            }
            HStack(spacing: Spacing.small) {
                Button {} label: { Label("Allow Access…", systemImage: "hand.raised.fill").frame(maxWidth: .infinity) }
                    .buttonStyle(ProminentButtonStyle(tint: Palette.caution))
                Button {} label: { Image(systemName: "stop.fill") }
                    .buttonStyle(SoftIconButtonStyle())
                    .disabled(true)
            }
            HStack {
                Button {} label: { Label("Settings", systemImage: "gearshape") }
                Spacer()
                KeycapLabel("⌃⌥⌘N")
                Spacer()
                Button("Quit") {}
            }
            .buttonStyle(QuietButtonStyle())
            SectionHeader("Panel")
            Panel {
                PanelRow("Only when idle", systemImage: "moon.zzz") {
                    Toggle("", isOn: .constant(true)).toggleStyle(.switch).controlSize(.mini).labelsHidden()
                }
                PanelDivider()
                PanelRow("Distance", systemImage: "ruler") { Text("8 pt").foregroundStyle(.secondary) }
            }
        }
        .padding(Spacing.large)
        .frame(width: Metrics.popoverWidth)
        .tint(Palette.accent)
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
    let renderer = SnapshotRenderer(output: output)

    renderer.render("design-system") { DesignSystemGallery() }
    await renderer.menuBar("ready") { _, _ in }
    await renderer.menuBar("running") { env, _ in
        env.engine.start()
        env.clock.advance(by: .seconds(18))
    }
    await renderer.menuBar("running-bounded") { env, viewModel in
        viewModel.durationSelection = .preset(SessionLength.presets[2])
        viewModel.style = .circular
        env.engine.start()
        env.clock.advance(by: .seconds(1_330))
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
        env.systemEvents.send(.screenLocked)
    }
    await renderer.menuBar("permission") { env, _ in
        env.permissions.isTrusted = false
        env.engine.start()
    }
    await renderer.menuBar("custom") { _, viewModel in
        viewModel.intervalSelection = .custom
        viewModel.incrementCustomInterval()
        viewModel.durationSelection = .custom
    }
    await renderer.menuBar("keepawake") { env, viewModel in
        viewModel.mode = .keepAwake
        env.engine.start()
        env.clock.advance(by: .seconds(754))
    }
    var oneMinute = NudgePreferences.default
    oneMinute.configuration.duration = .length(.clamped(minutes: 1))
    await renderer.menuBar("completed", preferences: oneMinute) { env, _ in
        env.engine.start()
        await env.settle()
        env.clock.advance(by: .seconds(60))
    }

    for pane in SettingsViewModel.Pane.allCases {
        renderer.settings(pane)
    }
    renderer.onboarding(step: 0)
    renderer.onboarding(step: 1)
    renderer.onboarding(step: 1, granted: true)
    renderer.onboarding(step: 2)
}

await run()
