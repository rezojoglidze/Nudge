import NudgeDesignSystem
import SwiftUI

struct PermissionStep: View {
    let viewModel: OnboardingViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Spacing.xLarge) {
            VStack(spacing: Spacing.medium) {
                Text(String.localized("Allow Accessibility Access"))
                    .font(Typography.displayTitle)
                Text(String.localized("macOS requires Accessibility access for apps that move the pointer. Nudge uses it only to post pointer movement. It never reads your screen or what you type."))
                    .font(Typography.displaySubtitle)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            SettingsRowIllustration(isOn: viewModel.isPermissionGranted)

            if viewModel.isPermissionGranted {
                Label(String.localized("Access granted"), systemImage: "checkmark.circle.fill")
                    .font(Typography.labelEmphasized)
                    .foregroundStyle(Palette.accent)
                    .transition(.opacity)
            } else {
                VStack(alignment: .leading, spacing: Spacing.small) {
                    InstructionRow(number: 1, text: .localized("Click Open System Settings."))
                    InstructionRow(number: 2, text: .localized("Turn on Nudge in the Accessibility list."))
                    InstructionRow(number: 3, text: .localized("Come back here. Nudge notices automatically."))
                }
                VStack(spacing: Spacing.xxSmall) {
                    Button(String.localized("Skip for Now"), action: viewModel.advance)
                        .buttonStyle(QuietButtonStyle())
                    Text(String.localized("Keep awake works without it."))
                        .font(Typography.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.isPermissionGranted)
    }
}

/// A miniature of the System Settings row the user is looking for.
private struct SettingsRowIllustration: View {
    let isOn: Bool

    private static let width: CGFloat = 300
    private static let iconSize: CGFloat = 26

    var body: some View {
        Panel {
            HStack(spacing: Spacing.medium) {
                AppIconView(size: Self.iconSize)
                Text(verbatim: "Nudge")
                    .font(Typography.labelEmphasized)
                Spacer()
                Toggle(String("Nudge"), isOn: .constant(isOn))
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .allowsHitTesting(false)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small + 2)
        }
        .frame(width: Self.width)
        .accessibilityHidden(true)
    }
}

private struct InstructionRow: View {
    let number: Int
    let text: String

    private static let badgeSize: CGFloat = 20

    var body: some View {
        HStack(spacing: Spacing.medium) {
            Text(verbatim: String(number))
                .font(Typography.supportingEmphasized)
                .foregroundStyle(Palette.accent)
                .frame(width: Self.badgeSize, height: Self.badgeSize)
                .background(Circle().fill(Palette.accentWash))
            Text(text)
                .font(Typography.label)
        }
        .accessibilityElement(children: .combine)
    }
}
