import NudgeDesignSystem
import SwiftUI

/// The panel’s actions, pinned under its content. Return triggers the primary one, except while the
/// custom interval field is open, where it finishes editing. Stop appears only while a session exists
/// and keeps a fixed width, so it never slides under the pointer.
struct PanelActions: View {
    let viewModel: MenuBarViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: Spacing.small + 1) {
                primary
                if viewModel.canStop {
                    Button(role: .destructive, action: viewModel.stop) {
                        Label(String.localized("Stop"), systemImage: "stop.fill")
                    }
                    .secondaryActionStyle()
                    .frame(width: geometry.size.width * Metrics.secondaryActionShare)
                    .transition(.opacity)
                }
            }
        }
        .frame(height: Metrics.primaryButtonHeight)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.page), value: viewModel.canStop)
    }

    private var primary: some View {
        let action = viewModel.primaryAction
        return Button(action: viewModel.performPrimaryAction) {
            HStack(spacing: Spacing.small) {
                Image(systemName: action.symbolName)
                    .contentTransition(.symbolEffect(.replace))
                Text(action.title)
                if let hint = viewModel.primaryShortcutHint {
                    Text(hint)
                        .font(Typography.shortcutHint)
                        .tracking(Typography.shortcutHintTracking)
                        .padding(.leading, Spacing.xSmall)
                        .accessibilityHidden(true)
                }
            }
        }
        .primaryActionStyle()
        .keyboardShortcut(viewModel.showsCustomIntervalEditor ? nil : .defaultAction)
        .accessibilityLabel(action.title)
        .accessibilityHint(viewModel.primaryShortcutHint.map { String.localized("Also \(ShortcutText.spoken($0)) from any app") } ?? "")
    }
}
