import NudgeCore
import NudgeDesignSystem
import SwiftUI

/// The menu bar panel.
public struct MenuBarView: View {
    @Bindable private var viewModel: MenuBarViewModel

    public init(viewModel: MenuBarViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(spacing: Spacing.large) {
            MenuBarHeader(phase: viewModel.phase)
            TimelineView(CountdownSchedule(isActive: viewModel.isCountdownLive, anchor: viewModel.countdownAnchor)) { _ in
                HeroSection(presentation: viewModel.hero())
            }
            IntervalSection(viewModel: viewModel)
            ConfigurationPanel(viewModel: viewModel)
            ActionBar(viewModel: viewModel)
            MenuBarFooter(viewModel: viewModel)
        }
        .padding(.horizontal, Spacing.large)
        .padding(.top, Spacing.large)
        .padding(.bottom, Spacing.medium)
        .frame(width: Metrics.popoverWidth)
        .tint(Palette.accent)
        .background(WindowVisibilityReader { viewModel.setPresented($0) })
    }
}

struct MenuBarHeader: View {
    let phase: SessionPhase

    var body: some View {
        HStack(spacing: Spacing.small) {
            AppIconView(size: Metrics.headerIconSize)
            Text("Nudge")
                .font(Typography.title)
            Spacer(minLength: Spacing.small)
            StatusBadge(title: phase.title, tone: phase.tone)
        }
    }
}
