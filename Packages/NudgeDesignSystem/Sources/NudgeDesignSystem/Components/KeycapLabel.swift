import SwiftUI

/// A keyboard shortcut as a row of small keycaps.
public struct KeycapLabel: View {
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.xSmall, style: .continuous)
        HStack(spacing: Spacing.xSmall - 1) {
            ForEach(Array(ShortcutText.keys(text).enumerated()), id: \.offset) { _, key in
                Text(key)
                    .font(Typography.keycap)
                    .foregroundStyle(Palette.titleText)
                    .padding(.horizontal, Spacing.xSmall + 1)
                    .frame(minWidth: Metrics.keycapMinWidth, minHeight: Metrics.keycapHeight)
                    .background(shape.fill(Palette.press))
                    .overlay(shape.strokeBorder(Palette.line, lineWidth: Metrics.hairline))
                    .shadow(color: .black.opacity(0.12), radius: 0.5, y: 1)
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ShortcutText.spoken(text))
    }
}

/// The shortcut as large, playfully tilted keycaps, alternating peach and lilac legends.
public struct KeycapHero: View {
    private let text: String
    private let isDimmed: Bool

    public init(_ text: String, isDimmed: Bool = false) {
        self.text = text
        self.isDimmed = isDimmed
    }

    public var body: some View {
        HStack(spacing: Spacing.xSmall) {
            ForEach(Array(ShortcutText.keys(text).enumerated()), id: \.offset) { index, key in
                HeroKey(key: key, isEven: index.isMultiple(of: 2))
            }
        }
        .opacity(isDimmed ? 0.45 : 1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ShortcutText.spoken(text))
    }
}

private struct HeroKey: View {
    let key: String
    let isEven: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.medium + 1, style: .continuous)
        Text(key)
            .font(Typography.keycapHero)
            .foregroundStyle(isEven ? Palette.accent : Palette.lilac)
            .padding(.horizontal, Spacing.medium)
            .frame(minWidth: Metrics.keycapHeroSize, minHeight: Metrics.keycapHeroSize - 1)
            .background(shape.fill(Palette.card))
            .overlay(shape.strokeBorder(Palette.line, lineWidth: Metrics.hairline))
            .background(
                shape
                    .fill(Palette.line)
                    .offset(y: Metrics.keycapHeroDepth)
            )
            .shadow(color: Palette.shadow, radius: 2, y: 1)
            .rotationEffect(.degrees(isEven ? -Metrics.keycapHeroTilt : Metrics.keycapHeroTilt + 1))
            .offset(y: isEven ? 0 : -Metrics.keycapHeroLift)
    }
}
