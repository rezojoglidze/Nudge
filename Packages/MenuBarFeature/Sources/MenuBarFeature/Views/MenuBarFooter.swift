import AppKit
import NudgeDesignSystem
import SwiftUI

struct MenuBarFooter: View {
    let viewModel: MenuBarViewModel
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(spacing: Spacing.small) {
            Rectangle()
                .fill(Palette.surfaceStroke)
                .frame(height: Metrics.hairline)
            HStack(spacing: Spacing.xSmall) {
                Button {
                    NSApplication.shared.activate()
                    openSettings()
                } label: {
                    Label("Settings", systemImage: "gearshape")
                }
                .keyboardShortcut(",", modifiers: .command)
                Spacer()
                if let shortcut = viewModel.shortcutText {
                    KeycapLabel(shortcut)
                        .help("Start or pause from anywhere")
                        .accessibilityLabel("Global shortcut \(shortcut)")
                }
                Spacer()
                Button("Quit", action: viewModel.quit)
                    .keyboardShortcut("q", modifiers: .command)
            }
            .buttonStyle(QuietButtonStyle())
            .padding(.horizontal, -Spacing.small)
        }
    }
}
