import AppKit
import NudgeDesignSystem
import SwiftUI

/// The Settings window: a persistent sidebar with the six destinations, and the selected page.
public struct SettingsView: View {
    @Bindable private var viewModel: SettingsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(viewModel: SettingsViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(selection: $viewModel.selectedPane)
                .frame(width: Metrics.sidebarWidth)
            Rectangle()
                .fill(Palette.line)
                .frame(width: Metrics.hairline)
                .accessibilityHidden(true)
            ZStack(alignment: .top) {
                page
                    .id(viewModel.selectedPane)
                    .transition(.settingsPage(reduceMotion: reduceMotion))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.page), value: viewModel.selectedPane)
        }
        .frame(width: Metrics.settingsWindow.width, height: Metrics.settingsWindow.height)
        .background(Palette.canvas)
        .foregroundStyle(Palette.primaryText)
        .tint(Palette.accent)
        .appLocale()
        .ignoresSafeArea()
        .background(SettingsWindowChrome(frontRequest: viewModel.frontRequest))
        .background(WindowVisibilityReader { viewModel.setVisible($0) })
        .onAppear(perform: viewModel.refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            viewModel.refresh()
        }
    }

    private var page: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 0) {
                if viewModel.selectedPane.showsTitle {
                    Text(viewModel.selectedPane.title)
                        .font(Typography.pageTitle)
                        .tracking(Typography.pageTitleTracking)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.bottom, Spacing.large)
                }
                content(for: viewModel.selectedPane)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Metrics.settingsContentInset - 2)
            .padding(.vertical, Metrics.settingsContentInset)
        }
        .scrollBounceBehavior(.basedOnSize)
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

/// A titled group on a Settings page.
struct SettingsSection<Content: View>: View {
    private let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            SectionHeader(title)
            content
        }
    }
}

/// Spacing between the sections of a page.
enum SettingsLayout {
    static let sectionSpacing: CGFloat = Spacing.xLarge + 1
}
