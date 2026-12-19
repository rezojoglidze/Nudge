import NudgeDesignSystem
import SwiftUI

struct WelcomeStep: View {
    private static var features: [(symbol: String, title: String, detail: String)] {
        [
            ("cursorarrow.motionlines", .localized("A gentle nudge"), .localized("Moves the pointer slightly at the interval you choose, then puts it back.")),
            ("cup.and.saucer", .localized("Stays awake"), .localized("Optionally keeps your Mac and display from sleeping.")),
            ("hand.raised", .localized("Out of your way"), .localized("Pauses the moment you touch the mouse, trackpad, or keyboard.")),
        ]
    }

    var body: some View {
        VStack(spacing: Spacing.xxLarge) {
            VStack(spacing: Spacing.medium) {
                AppIconView(size: Metrics.onboardingIconSize)
                    .shadow(color: Palette.shadow, radius: Metrics.iconShadowRadius, y: Metrics.iconShadowOffset)
                Text(String.localized("Welcome to Nudge"))
                    .font(Typography.displayTitle)
                Text(String.localized("Keeps your Mac awake and your status active, only while you’re away."))
                    .font(Typography.displaySubtitle)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(alignment: .leading, spacing: Spacing.large) {
                ForEach(Self.features, id: \.symbol) { feature in
                    FeatureRow(symbol: feature.symbol, title: feature.title, detail: feature.detail)
                }
            }
        }
    }
}

struct FeatureRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            Image(systemName: symbol)
                .font(Typography.featureSymbol)
                .foregroundStyle(Palette.accent)
                .frame(width: Metrics.featureIconSize, height: Metrics.featureIconSize)
                .background(
                    RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                        .fill(Palette.accentWash)
                )
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(title)
                    .font(Typography.labelEmphasized)
                Text(detail)
                    .font(Typography.label)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}
