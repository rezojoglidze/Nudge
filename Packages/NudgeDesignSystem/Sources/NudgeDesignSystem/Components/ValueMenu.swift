import SwiftUI

/// A trailing row value in the accent color that opens a menu of choices: "1 minute ⌃⌄".
/// Put a `Picker` with `.pickerStyle(.inline)` in `content` to get native checkmarks.
public struct ValueMenu<Content: View>: View {
    private let title: String
    private let value: String
    private let content: Content

    public init(_ title: String, value: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.value = value
        self.content = content()
    }

    public var body: some View {
        Menu {
            content
        } label: {
            ValueMenuLabel(value: value)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

private struct ValueMenuLabel: View {
    let value: String
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Spacing.small - 2) {
            Text(value)
                .font(Typography.pickerValue)
                .foregroundStyle(Palette.accent)
                .contentTransition(.opacity)
            Image(systemName: "chevron.up.chevron.down")
                .font(Typography.inlineSymbol)
                .imageScale(.small)
                .foregroundStyle(Palette.secondaryText)
        }
        .padding(.horizontal, Spacing.small - 2)
        .padding(.vertical, Spacing.xSmall)
        .background(RoundedRectangle(cornerRadius: Radius.small - 2, style: .continuous).fill(isHovered ? Palette.press : .clear))
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
    }
}

/// One half of the panel's timing pair: a caption with a symbol over the chosen value, as a menu.
public struct PairTile<Content: View>: View {
    private let caption: String
    private let systemImage: String
    private let value: String
    private let content: Content

    public init(_ caption: String, systemImage: String, value: String, @ViewBuilder content: () -> Content) {
        self.caption = caption
        self.systemImage = systemImage
        self.value = value
        self.content = content()
    }

    public var body: some View {
        Menu {
            content
        } label: {
            PairTileLabel(caption: caption, systemImage: systemImage, value: value)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .accessibilityLabel(caption)
        .accessibilityValue(value)
    }
}

private struct PairTileLabel: View {
    let caption: String
    let systemImage: String
    let value: String
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
        VStack(alignment: .leading, spacing: Spacing.xxSmall + 1) {
            HStack(spacing: Spacing.small - 2) {
                Image(systemName: systemImage)
                    .font(Typography.supporting)
                Text(caption)
                    .font(Typography.supporting)
                    .lineLimit(1)
            }
            .foregroundStyle(Palette.secondaryText)
            HStack(spacing: Spacing.xSmall) {
                Text(value)
                    .font(Typography.pairValue)
                    .foregroundStyle(Palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .contentTransition(.opacity)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(Typography.inlineSymbol)
                    .imageScale(.small)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.top, Spacing.small + 2)
        .padding(.bottom, Spacing.small)
        .frame(maxWidth: .infinity, minHeight: Metrics.pairHeight, alignment: .leading)
        .background(shape.fill(isHovered ? Palette.nav : Palette.press))
        .contentShape(shape)
        .onHover { isHovered = $0 }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
    }
}
