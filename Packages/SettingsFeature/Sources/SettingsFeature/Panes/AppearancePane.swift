import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct AppearancePane: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                SettingsSection(.localized("Theme")) {
                    ChoiceRow(title: .localized("Theme"), options: AppearanceMode.allCases, selection: $viewModel.theme, label: \.title) { theme, selected in
                        VStack(spacing: Spacing.small - 1) {
                            ThemeMiniature(theme: theme)
                            ChoiceCaption(isSelected: selected) {
                                Text(theme.title)
                            }
                        }
                        .padding(Spacing.xSmall)
                        .padding(.bottom, Spacing.xxSmall)
                    }
                }
                MenuBarPreview(image: MenuBarIconRenderer.image(
                    symbolName: viewModel.menuBarIcon.previewSymbolName,
                    text: viewModel.menuBarPreviewText
                ))
            }
            SettingsSection(.localized("Menu bar icon")) {
                ChoiceRow(title: .localized("Menu bar icon"), options: MenuBarIconStyle.allCases, selection: $viewModel.menuBarIcon, label: \.title) { style, selected in
                    ChoiceCaption(isSelected: selected) {
                        HStack(spacing: Spacing.small) {
                            Image(nsImage: MenuBarIconRenderer.image(symbolName: style.symbolName(for: .ready, mode: nil), text: nil))
                                .renderingMode(.template)
                            Text(style.title)
                        }
                    }
                    .frame(minHeight: Metrics.choiceHeight)
                }
            }
            SettingsSection(.localized("Countdown")) {
                SegmentedPicker(.localized("Countdown"), options: MenuBarCountdown.allCases, selection: $viewModel.menuBarCountdown, text: \.title)
                Footnote(.localized("Shown beside the menu bar icon while a session runs."))
            }
        }
    }
}

/// Tiles that each show an option. The chosen one is outlined, tinted and checked, so it never relies
/// on color alone. VoiceOver sees a native picker.
private struct ChoiceRow<Option: Hashable, Tile: View>: View {
    let title: String
    let options: [Option]
    @Binding var selection: Option
    let label: (Option) -> String
    @ViewBuilder let tile: (Option, Bool) -> Tile
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Spacing.small + 2) {
            ForEach(options, id: \.self) { option in
                ChoiceTile(isSelected: option == selection) {
                    withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.selection)) {
                        selection = option
                    }
                } content: {
                    tile(option, option == selection)
                }
            }
        }
        .accessibilityRepresentation {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(label(option)).tag(option)
                }
            }
        }
    }
}

private struct ChoiceTile<Content: View>: View {
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let content: () -> Content
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
        Button(action: action) {
            content()
                .font(Typography.label)
                .foregroundStyle(isSelected ? Palette.accent : Palette.titleText)
                .frame(maxWidth: .infinity)
                .background(shape.fill(isSelected ? Palette.accentWash : isHovered ? Palette.press : Palette.card))
                .overlay(shape.strokeBorder(isSelected ? Palette.accent : Palette.line, lineWidth: isSelected ? 1.5 : Metrics.hairline))
                .contentShape(shape)
        }
        .buttonStyle(PressScaleButtonStyle())
        .onHover { isHovered = $0 }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
    }
}

/// The check belongs to the caption. Its overlay never shifts the title or covers the preview.
private struct ChoiceCaption<Content: View>: View {
    let isSelected: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: .infinity)
            .overlay(alignment: .trailing) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(Typography.supportingEmphasized)
                        .foregroundStyle(Palette.accent)
                        .padding(.trailing, Spacing.small)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
    }
}

/// A text-free window over an Orbit wallpaper. System is split down the middle.
private struct ThemeMiniature: View {
    let theme: AppearanceMode

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small - 2, style: .continuous)
        ZStack {
            OrbitBackdrop()
            switch theme {
            case .light: window.environment(\.colorScheme, .light)
            case .dark: window.environment(\.colorScheme, .dark)
            case .system:
                window.environment(\.colorScheme, .dark)
                    .overlay {
                        window.environment(\.colorScheme, .light)
                            .mask(alignment: .leading) {
                                GeometryReader { geometry in
                                    Rectangle().frame(width: geometry.size.width / 2)
                                }
                            }
                    }
            }
        }
        .frame(height: Metrics.themePreviewHeight)
        .clipShape(shape)
        .accessibilityHidden(true)
    }

    private var window: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.xSmall, style: .continuous)
        return VStack(alignment: .leading, spacing: Spacing.small - 2) {
            Rectangle()
                .fill(Palette.line)
                .frame(height: Spacing.medium - 1)
            VStack(alignment: .leading, spacing: Spacing.small - 2) {
                Capsule().fill(Palette.ringTrack).frame(height: Spacing.small - 1)
                Capsule().fill(Palette.action).frame(height: Spacing.small - 1)
            }
            .padding(.horizontal, Spacing.medium)
            Spacer(minLength: 0)
        }
        .background(Palette.canvas)
        .clipShape(shape)
        .shadow(color: Palette.shadow, radius: 5, y: 3)
        .padding(.horizontal, Spacing.xLarge + 2)
        .padding(.vertical, Spacing.small + 2)
    }
}

/// The selected icon and countdown as they'd sit in the menu bar.
private struct MenuBarPreview: View {
    let image: NSImage

    var body: some View {
        HStack(spacing: Spacing.medium + 1) {
            Text(String.localized("Menu bar preview"))
                .font(Typography.caption)
                .foregroundStyle(Palette.secondaryText)
            Spacer(minLength: Spacing.small)
            Image(nsImage: image)
                .renderingMode(.template)
                .foregroundStyle(Palette.primaryText)
                .accessibilityLabel(String.localized("Nudge icon preview"))
            Image(systemName: "wifi")
                .accessibilityHidden(true)
            Image(systemName: "battery.75percent")
                .accessibilityHidden(true)
            Text(verbatim: "9:41")
                .font(Typography.labelEmphasized)
                .monospacedDigit()
                .accessibilityHidden(true)
        }
        .font(Typography.label)
        .foregroundStyle(Palette.primaryText)
        .padding(.horizontal, Spacing.medium)
        .frame(height: Metrics.menuBarPreviewHeight)
        .background(RoundedRectangle(cornerRadius: Radius.small, style: .continuous).fill(Palette.rail))
        .accessibilityElement(children: .combine)
    }
}
