import AppKit
import NudgeDesignSystem
import SwiftUI

struct ShortcutsPane: View {
    let viewModel: SettingsViewModel
    @State private var recorder = ShortcutRecorderModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing) {
            VStack(alignment: .leading, spacing: Spacing.small + 2) {
                hero
                Panel {
                    PanelRow("Start, pause or resume", minHeight: Metrics.settingsRowHeight + Spacing.small) {
                        ShortcutRecorderControls(viewModel: viewModel, model: recorder)
                    }
                }
                feedback
                if !viewModel.isDefaultShortcut && !viewModel.isRecordingShortcut {
                    Button("Restore default shortcut", action: viewModel.restoreDefaultShortcut)
                        .buttonStyle(TextActionButtonStyle())
                        .padding(.leading, Spacing.xSmall - Spacing.small)
                        .transition(.opacity)
                }
                Footnote("Works from any app, even when the panel is closed.")
            }
            SettingsSection("Recording controls") {
                Panel {
                    PanelRow("Cancel recording", minHeight: Metrics.settingsRowHeight) {
                        KeycapLabel("Esc")
                    }
                    PanelDivider()
                    PanelRow("Clear shortcut", minHeight: Metrics.settingsRowHeight) {
                        KeycapLabel("Delete")
                    }
                }
                Footnote("Hold Command, Option or Control and press another key. A function key also works on its own.")
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.isRecordingShortcut)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.shortcut)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: recorder.hint)
        .onDisappear(perform: recorder.stop)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in recorder.stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in recorder.stop() }
    }

    @ViewBuilder
    private var hero: some View {
        Group {
            if let shortcut = viewModel.shortcut {
                KeycapHero(shortcut.displayString, isDimmed: viewModel.isRecordingShortcut)
            } else {
                Image(systemName: "keyboard")
                    .font(Typography.keyboardHeroSymbol)
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityLabel("No shortcut")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Spacing.large + 1)
        .padding(.bottom, Spacing.large + 3)
        .transition(.opacity)
    }

    @ViewBuilder
    private var feedback: some View {
        if viewModel.isRecordingShortcut {
            Callout(title: "Press your shortcut", message: recordingMessage, systemImage: "record.circle")
                .transition(.reveal(reduceMotion: reduceMotion))
        } else if let error = viewModel.shortcutError {
            Callout(.warning, title: "Shortcut not changed", message: error, systemImage: "exclamationmark.triangle.fill")
                .transition(.reveal(reduceMotion: reduceMotion))
        } else if viewModel.isShortcutUnavailable {
            Callout(
                .warning,
                title: "Shortcut unavailable",
                message: "Another app may be using it. Try again, or record a different one.",
                systemImage: "exclamationmark.triangle.fill"
            ) {
                Button("Try again") { viewModel.setShortcut(viewModel.shortcut) }
                    .buttonStyle(TextActionButtonStyle())
            }
            .transition(.reveal(reduceMotion: reduceMotion))
        }
    }

    private var recordingMessage: String {
        recorder.hint ?? "Use ⌘, ⌥ or ⌃ with a key, or press a function key. Your current shortcut stays until a new one is recorded."
    }
}
