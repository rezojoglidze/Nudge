import NudgeCore
import NudgeDesignSystem
import SwiftUI

/// A running, waiting or paused session: the meter, what the session is doing, and the settings it
/// still lets you adjust. Only this part re-renders as the countdown ticks.
struct LiveSession: View {
    @Bindable var viewModel: MenuBarViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Spacing.small) {
            TimelineView(CountdownSchedule(isActive: viewModel.isCountdownLive, anchor: viewModel.countdownAnchor)) { _ in
                let hero = viewModel.hero()
                VStack(spacing: Spacing.small) {
                    SessionMeter(presentation: hero)
                    details(durationDetail: hero.durationDetail)
                }
            }
            adjust
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.isAdjustingSession)
    }

    private func details(durationDetail: String) -> some View {
        VStack(spacing: 0) {
            DetailRow(title: .localized("Session"), value: viewModel.sessionModeTitle)
            if viewModel.movementControlsEnabled {
                PanelDivider()
                DetailRow(title: .localized("Movement"), value: viewModel.movementSummary)
            }
            PanelDivider()
            DetailRow(title: .localized("Duration"), value: durationDetail)
        }
    }

    @ViewBuilder
    private var adjust: some View {
        Button(action: viewModel.toggleAdjustingSession) {
            HStack(spacing: Spacing.xSmall) {
                Text(viewModel.isAdjustingSession ? String.localized("Hide adjustments") : String.localized("Adjust session"))
                Image(systemName: viewModel.isAdjustingSession ? "chevron.up" : "chevron.down")
                    .font(Typography.inlineSymbol)
            }
        }
        .buttonStyle(TextActionButtonStyle())
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, -Spacing.small + 2)
        .accessibilityHint(String.localized("Shows the settings that apply to this session right away"))

        if viewModel.isAdjustingSession {
            SessionAdjustments(viewModel: viewModel)
                .transition(.reveal(reduceMotion: reduceMotion))
        }
    }
}

/// Everything a running session picks up immediately. Mode and duration stay fixed until it stops.
private struct SessionAdjustments: View {
    @Bindable var viewModel: MenuBarViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            if viewModel.movementControlsEnabled {
                PathEditor(viewModel: viewModel)
                IntervalTile(viewModel: viewModel)
                IntervalEditor(viewModel: viewModel)
                IdleRows(viewModel: viewModel)
            }
            if viewModel.showsSleepControls {
                ToggleRow(.localized("Keep display on"), systemImage: "display", isOn: $viewModel.keepsDisplayOn)
            }
            Footnote(.localized("Changes apply right away. Mode and duration stay as they are until you stop."))
        }
    }
}

private struct DetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: Spacing.small) {
            Text(title)
                .font(Typography.label)
                .foregroundStyle(Palette.primaryText)
            Spacer(minLength: Spacing.small)
            Text(value)
                .font(Typography.numericSupporting)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .frame(minHeight: Metrics.rowHeight)
        .accessibilityElement(children: .combine)
    }
}

/// The dial, then either a labeled countdown or a state title with what happens next.
struct SessionMeter: View {
    let presentation: HeroPresentation
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Spacing.small - 2) {
            CountdownRing(progress: presentation.progress, tint: presentation.tone.color) {
                Image(systemName: presentation.symbolName)
                    .font(Typography.dialSymbol)
                    .foregroundStyle(presentation.tone.color)
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.bottom, Spacing.small)
            value
        }
        .padding(.vertical, Spacing.medium)
        .padding(.horizontal, Spacing.small)
        .frame(maxWidth: .infinity)
        .background(
            RadialGradient(colors: [Palette.meterBloom, .clear], center: UnitPoint(x: 0.5, y: 0.2), startRadius: 0, endRadius: Metrics.meterHeight)
                .clipShape(RoundedRectangle(cornerRadius: Radius.xLarge, style: .continuous))
        )
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.value), value: presentation.tone)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(presentation.accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
    }

    @ViewBuilder
    private var value: some View {
        switch presentation.value {
        case .countdown(let text):
            Text(presentation.caption)
                .font(Typography.supporting)
                .foregroundStyle(Palette.secondaryText)
            Text(text)
                .font(Typography.countdown)
                .tracking(Typography.countdownTracking)
                .foregroundStyle(Palette.primaryText)
                .contentTransition(.numericText(countsDown: true))
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.selection), value: text)
        case .title(let text):
            Text(text)
                .font(Typography.stateTitle)
                .tracking(Typography.stateTitleTracking)
                .foregroundStyle(Palette.primaryText)
                .multilineTextAlignment(.center)
            Text(presentation.detail)
                .font(Typography.supporting)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
