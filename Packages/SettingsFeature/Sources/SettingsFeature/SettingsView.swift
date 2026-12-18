import NudgeDesignSystem
import SwiftUI

/// The Settings window: one tab per category, each a grouped form.
public struct SettingsView: View {
    @Bindable private var viewModel: SettingsViewModel

    public init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        TabView(selection: $viewModel.selectedPane) {
            ForEach(SettingsViewModel.Pane.allCases) { pane in
                content(for: pane)
                    .frame(width: Metrics.settingsWidth)
                    .tabItem { Label(pane.title, systemImage: pane.symbolName) }
                    .tag(pane)
            }
        }
        .tint(Palette.accent)
        .onAppear(perform: viewModel.refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            viewModel.refresh()
        }
    }

    @ViewBuilder
    private func content(for pane: SettingsViewModel.Pane) -> some View {
        switch pane {
        case .general: GeneralPane(viewModel: viewModel)
        case .movement: MovementPane(viewModel: viewModel)
        case .power: PowerPane(viewModel: viewModel)
        case .appearance: AppearancePane(viewModel: viewModel)
        case .shortcuts: ShortcutsPane(viewModel: viewModel)
        case .about: AboutPane(appInfo: viewModel.appInfo)
        }
    }
}

/// Shared form chrome for settings panes.
struct SettingsForm<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        Form {
            content
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Secondary explanatory text under a setting.
struct SettingFootnote: View {
    private let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}
