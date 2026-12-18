import AppKit
import NudgeDesignSystem
import SwiftUI

/// Brand, session status, Settings and a More menu for the rarely used actions.
struct MenuBarHeader: View {
    let viewModel: MenuBarViewModel
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            BrandMark()
            Spacer(minLength: Spacing.small)
            if let status = viewModel.headerStatus {
                StatusIndicator(title: status.title, tone: status.tone)
                    .padding(.trailing, Spacing.xSmall)
                    .transition(.opacity)
            }
            Button {
                open(.lastViewed)
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(ToolButtonStyle())
            .keyboardShortcut(",", modifiers: .command)
            .help("Settings (⌘,)")
            .accessibilityLabel("Settings")

            Menu {
                Button("Settings…") { open(.lastViewed) }
                Button("Keyboard Shortcut…") { open(.shortcuts) }
                Button("About Nudge") { open(.about) }
                Divider()
                Button("Quit Nudge", action: viewModel.quit)
                    .keyboardShortcut("q", modifiers: .command)
            } label: {
                ToolMenuLabel(systemImage: "ellipsis")
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("More")
            .accessibilityLabel("More")
        }
    }

    private func open(_ destination: MenuBarViewModel.SettingsDestination) {
        viewModel.openSettings(destination)
        NSApplication.shared.activate()
        openSettings()
    }
}
