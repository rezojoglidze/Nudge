import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct AppearancePane: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        SettingsForm {
            Section {
                Picker("Appearance", selection: $viewModel.theme) {
                    ForEach(AppearanceMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }
            Section("Menu Bar") {
                LabeledContent("Icon") {
                    HStack(spacing: Spacing.small) {
                        ForEach(MenuBarIconStyle.allCases, id: \.self) { style in
                            IconStyleTile(style: style, isSelected: viewModel.menuBarIcon == style) {
                                viewModel.menuBarIcon = style
                            }
                        }
                    }
                }
                Picker("Countdown", selection: $viewModel.menuBarCountdown) {
                    ForEach(MenuBarCountdown.allCases, id: \.self) { countdown in
                        Text(countdown.title).tag(countdown)
                    }
                }
            }
        }
    }
}

private struct IconStyleTile: View {
    let style: MenuBarIconStyle
    let isSelected: Bool
    let action: () -> Void

    private static let size = CGSize(width: 64, height: 52)

    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.xSmall) {
                Image(systemName: style.previewSymbolName)
                    .font(Typography.tileSymbol)
                    .frame(height: Metrics.tileSymbolHeight)
                Text(style.title)
                    .font(Typography.caption)
            }
            .foregroundStyle(isSelected ? Palette.accent : .secondary)
            .frame(width: Self.size.width, height: Self.size.height)
            .background(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(isSelected ? Palette.accentWash : Palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .strokeBorder(isSelected ? Palette.accent : Palette.surfaceStroke, lineWidth: isSelected ? 1.5 : Metrics.hairline)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(style.title) icon")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
