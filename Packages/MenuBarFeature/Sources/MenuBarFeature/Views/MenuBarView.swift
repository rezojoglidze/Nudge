import AppKit
import NudgeCore
import NudgeDesignSystem
import SwiftUI

/// The menu bar panel. Setup and a live session are different tasks, so only one is shown. The actions
/// stay pinned under the content, which scrolls only when the screen is too short for it.
public struct MenuBarView: View {
    @Bindable private var viewModel: MenuBarViewModel
    private let screenHeight: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Header, actions and insets around the scrolling content.
    private static let chromeAllowance: CGFloat = 150

    /// `screenHeight` overrides the visible height of the main screen, for rendering compact layouts.
    public init(viewModel: MenuBarViewModel, screenHeight: CGFloat? = nil) {
        self.viewModel = viewModel
        self.screenHeight = screenHeight
    }

    public var body: some View {
        VStack(spacing: 0) {
            MenuBarHeader(viewModel: viewModel)
                .padding(.bottom, Spacing.medium)
            HeightLimitedScroll(limit: scrollLimit) {
                content
                    .frame(maxWidth: .infinity)
                    .transition(.page(reduceMotion: reduceMotion))
                    .id(viewModel.content)
            }
            PanelActions(viewModel: viewModel)
                .padding(.top, Spacing.medium)
        }
        .padding(Metrics.panelInset)
        .frame(width: Metrics.popoverWidth)
        .background(Palette.canvasGradient)
        .clipShape(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous).strokeBorder(Palette.panelEdge, lineWidth: Metrics.hairline))
        .foregroundStyle(Palette.primaryText)
        .tint(Palette.accent)
        .appLocale()
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.page), value: viewModel.content)
        .background(WindowVisibilityReader { viewModel.setPresented($0) })
        .onChange(of: viewModel.content) { viewModel.recordScreen() }
        .background(QuitShortcut(action: viewModel.quit))
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.content {
        case .setup: SetupSection(viewModel: viewModel)
        case .live: LiveSession(viewModel: viewModel)
        case .completed: CompletionView(viewModel: viewModel)
        }
    }

    private var scrollLimit: CGFloat {
        let screen = screenHeight ?? NSScreen.main?.visibleFrame.height ?? .greatestFiniteMagnitude
        return max(Metrics.orbitHeight * 2, screen - Metrics.panelScreenMargin - Self.chromeAllowance)
    }
}

/// ⌘Q works while the panel is key, even though Quit lives in the More menu.
private struct QuitShortcut: View {
    let action: () -> Void

    var body: some View {
        Button(String.localized("Quit Nudge"), action: action)
            .keyboardShortcut("q", modifiers: .command)
            .opacity(0)
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .focusable(false)
            .accessibilityHidden(true)
    }
}
