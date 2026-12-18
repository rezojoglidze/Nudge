import NudgeDesignSystem
import SwiftUI

struct ActionBar: View {
    let viewModel: MenuBarViewModel

    var body: some View {
        HStack(spacing: Spacing.small) {
            Button(action: viewModel.performPrimaryAction) {
                Label(viewModel.primaryAction.title, systemImage: viewModel.primaryAction.symbolName)
                    .frame(maxWidth: .infinity)
                    .contentTransition(.symbolEffect(.replace))
            }
            .primaryActionStyle(tint: viewModel.primaryAction == .grantAccess ? Palette.caution : Palette.accent)
            .keyboardShortcut(.defaultAction)

            Button(action: viewModel.stop) {
                Image(systemName: "stop.fill")
            }
            .secondaryActionStyle()
            .disabled(!viewModel.canStop)
            .help("Stop session")
            .accessibilityLabel("Stop session")
        }
    }
}
