import NudgeDesignSystem
import SwiftUI

/// The countdown ring and the time until the next nudge.
struct HeroSection: View {
    let presentation: HeroPresentation
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let valueHeight: CGFloat = 40

    var body: some View {
        HStack(spacing: Spacing.large) {
            CountdownRing(progress: presentation.progress, tint: presentation.tone.color) {
                Image(systemName: presentation.symbolName)
                    .font(Typography.heroSymbol)
                    .foregroundStyle(presentation.tone.color)
                    .contentTransition(.symbolEffect(.replace))
            }
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(presentation.caption)
                    .font(Typography.captionEmphasized)
                    .foregroundStyle(.secondary)
                value
                    .frame(height: Self.valueHeight, alignment: .leading)
                Text(presentation.detail)
                    .font(Typography.detail)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.smooth), value: presentation.tone)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
    }

    @ViewBuilder
    private var value: some View {
        switch presentation.value {
        case .countdown(let text):
            Text(text)
                .font(Typography.countdown)
                .tracking(-0.5)
                .contentTransition(.numericText(countsDown: true))
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.snappy), value: text)
        case .title(let text):
            Text(text)
                .font(Typography.heroTitle)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}
