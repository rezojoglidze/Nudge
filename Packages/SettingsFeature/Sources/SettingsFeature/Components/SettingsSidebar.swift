import NudgeDesignSystem
import SwiftUI

/// The brand and the six destinations. The selection slides between items; ⌘1–⌘6 jump directly.
struct SettingsSidebar: View {
    @Binding var selection: SettingsViewModel.Pane
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall - 1) {
            BrandMark(iconSize: Metrics.sidebarIconSize, font: Typography.sidebarBrand, caption: .localized("Settings"))
                .padding(.top, Metrics.sidebarTopInset)
                .padding(.bottom, Spacing.xLarge)
            ForEach(Array(SettingsViewModel.Pane.allCases.enumerated()), id: \.element) { index, pane in
                SidebarItem(pane: pane, isSelected: pane == selection, namespace: namespace) {
                    withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.selection)) {
                        selection = pane
                    }
                }
                .keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: .command)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.small + 2)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Palette.sidebarGradient)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String.localized("Settings sections"))
    }
}

private struct SidebarItem: View {
    let pane: SettingsViewModel.Pane
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    @State private var isHovered = false
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
        Button(action: action) {
            HStack(spacing: Spacing.small) {
                Image(systemName: pane.symbolName)
                    .font(Typography.navigationSymbol)
                    .foregroundStyle(isSelected ? Palette.accent : Palette.secondaryText)
                    .frame(width: Metrics.brandArtworkSide(for: Metrics.sidebarIconSize))
                Text(pane.title)
                    .font(Typography.navigation)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundStyle(isSelected ? Palette.accent : Palette.titleText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.trailing, Spacing.small + 2)
            .frame(maxWidth: .infinity, minHeight: Metrics.sidebarItemHeight, alignment: .leading)
            .background {
                if isSelected {
                    shape
                        .fill(Palette.nav)
                        .overlay {
                            if contrast == .increased { shape.strokeBorder(Palette.accent, lineWidth: Metrics.hairline) }
                        }
                        .matchedGeometryEffect(id: "selection", in: namespace)
                } else if isHovered {
                    shape.fill(Palette.press)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
        .accessibilityLabel(pane.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
