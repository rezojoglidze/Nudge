import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct ReadyStep: View {
    let shortcutText: String?
    let iconStyle: MenuBarIconStyle

    var body: some View {
        VStack(spacing: Spacing.xxLarge) {
            VStack(spacing: Spacing.medium) {
                Image(systemName: "checkmark.seal.fill")
                    .font(Typography.sealSymbol)
                    .foregroundStyle(Palette.accent)
                    .symbolRenderingMode(.hierarchical)
                Text(String.localized("You’re all set"))
                    .font(Typography.displayTitle)
                Text(String.localized("Nudge lives in your menu bar. Click its icon to choose an interval and start a session."))
                    .font(Typography.displaySubtitle)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            MenuBarIllustration(iconStyle: iconStyle)
            if let shortcutText {
                HStack(spacing: Spacing.small) {
                    Text(String.localized("Press"))
                    KeycapLabel(shortcutText)
                    Text(String.localized("to start or pause from anywhere."))
                }
                .font(Typography.label)
                .foregroundStyle(Palette.secondaryText)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// A stylized menu bar with Nudge's icon highlighted.
private struct MenuBarIllustration: View {
    let iconStyle: MenuBarIconStyle
    private static let height: CGFloat = 30

    var body: some View {
        HStack(spacing: Spacing.large) {
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            Image(nsImage: MenuBarIconRenderer.image(
                symbolName: iconStyle.symbolName(for: .ready, mode: nil),
                text: nil
            ))
                .renderingMode(.template)
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, Spacing.small)
                .padding(.vertical, Spacing.xSmall)
                .background(Capsule().fill(Palette.accentWash))
            Text(verbatim: "9:41")
                .monospacedDigit()
        }
        .font(Typography.inlineSymbol)
        .foregroundStyle(Palette.secondaryText)
        .padding(.horizontal, Spacing.large)
        .frame(height: Self.height)
        .background(Capsule().fill(Palette.press))
        .overlay(Capsule().strokeBorder(Palette.line, lineWidth: Metrics.hairline))
        .accessibilityHidden(true)
    }
}
