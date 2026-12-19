import NudgeCore
import NudgeDesignSystem
import SwiftUI

/// Choosing what the next session does. Only the controls the selected mode uses are shown.
struct SetupSection: View {
    @Bindable var viewModel: MenuBarViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Bumped when a distance drag ends, so the illustration plays the new path once.
    @State private var replays = 0

    var body: some View {
        VStack(spacing: Spacing.medium) {
            if viewModel.showsMenuBarTip {
                Callout(
                    message: .localized("Nudge stays in your menu bar. Click its icon anytime to manage your sessions."),
                    systemImage: "menubar.arrow.up.rectangle"
                ) {
                    Button(String.localized("Got it"), action: viewModel.dismissMenuBarTip)
                        .buttonStyle(TextActionButtonStyle())
                }
                .transition(.reveal(reduceMotion: reduceMotion))
            }
            ModePicker(selection: $viewModel.mode)
            notice
            if viewModel.movementControlsEnabled {
                PathOverview(viewModel: viewModel, replayToken: replays)
                if viewModel.isEditingPath {
                    PathEditor(viewModel: viewModel) { replays &+= 1 }
                        .transition(.reveal(reduceMotion: reduceMotion))
                }
            } else {
                AwakeCard(detail: viewModel.awakeDetail)
                    .transition(.opacity)
            }
            VStack(spacing: Spacing.xSmall) {
                if viewModel.movementControlsEnabled {
                    TimingPair(viewModel: viewModel)
                }
                rows
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.mode)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.isEditingPath)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.needsAccess)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.showsMenuBarTip)
    }

    @ViewBuilder
    private var notice: some View {
        if viewModel.needsAccess {
            Callout(
                .warning,
                title: .localized("Pointer access needed"),
                message: .localized("Allow Accessibility in System Settings to move the pointer. Awake works without it."),
                systemImage: "hand.raised.fill"
            ) {
                Button(String.localized("Use Awake instead"), action: viewModel.useAwake)
                    .buttonStyle(TextActionButtonStyle())
            }
            .transition(.reveal(reduceMotion: reduceMotion))
        } else if let failure = viewModel.failureMessage {
            Callout(.warning, title: .localized("Session stopped"), message: failure, systemImage: "exclamationmark.triangle.fill") {
                Button(String.localized("Dismiss"), action: viewModel.dismissFailure)
                    .buttonStyle(TextActionButtonStyle())
            }
            .transition(.reveal(reduceMotion: reduceMotion))
        }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            if viewModel.movementControlsEnabled {
                IdleRows(viewModel: viewModel)
            } else {
                PanelRow(.localized("Duration"), systemImage: "timer") {
                    DurationMenu(viewModel: viewModel)
                }
                DurationEditor(viewModel: viewModel)
            }
            if viewModel.showsSleepControls {
                PanelDivider()
                ToggleRow(.localized("Keep display on"), systemImage: "display", isOn: $viewModel.keepsDisplayOn)
                    .transition(.reveal(reduceMotion: reduceMotion))
            }
        }
    }
}

/// The illustration with the chosen path. Its copy opens the path editor.
struct PathOverview: View {
    let viewModel: MenuBarViewModel
    var replayToken = 0

    var body: some View {
        OrbitCard(style: viewModel.style, distance: viewModel.distancePoints, replayToken: replayToken) {
            Button(action: viewModel.toggleEditingPath) {
                OrbitCaption(style: viewModel.style, distanceLabel: viewModel.travelLabel) {
                    OrbitLinkLabel(
                        viewModel.isEditingPath ? .localized("Done") : .localized("Edit path"),
                        systemImage: viewModel.isEditingPath ? "checkmark" : "chevron.right"
                    )
                }
            }
            .buttonStyle(OrbitCopyButtonStyle())
            .accessibilityLabel(viewModel.isEditingPath ? String.localized("Done editing path") : String.localized("Edit pointer path"))
            .accessibilityValue([viewModel.style.title, viewModel.travelLabel].joined(separator: ", "))
        }
    }
}

/// Style, distance and the real pointer test.
struct PathEditor: View {
    @Bindable var viewModel: MenuBarViewModel
    var onDistanceCommitted: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            MovementStylePicker(selection: $viewModel.style)
            if viewModel.distanceEnabled {
                PanelRow(.localized("Distance"), minHeight: Metrics.compactRowHeight) {
                    DistanceSlider(
                        value: $viewModel.distance,
                        in: viewModel.distanceRange,
                        label: viewModel.distanceLabel,
                        width: Metrics.compactSliderWidth,
                        onEditingEnded: onDistanceCommitted
                    )
                }
            } else {
                Footnote(.localized("Subtle always moves 1 point. Your distance is kept for the other paths."))
                    .padding(.vertical, Spacing.xSmall)
            }
            PointerTestButton(viewModel: viewModel)
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.distanceEnabled)
    }
}

/// Moves the real pointer once. Hidden while access is missing; the callout explains why.
struct PointerTestButton: View {
    let viewModel: MenuBarViewModel

    var body: some View {
        if !viewModel.needsAccess {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Button {
                    Task { await viewModel.previewMovement() }
                } label: {
                    Label(String.localized("Test real pointer"), systemImage: "cursorarrow.rays")
                }
                .buttonStyle(TextActionButtonStyle())
                .disabled(viewModel.isMoving)
                .help(String.localized("Moves your real pointer once with this path, then puts it back"))
                .padding(.leading, -Spacing.small + 2)
                if let message = viewModel.pointerTestMessage {
                    Footnote(message, tone: .critical)
                }
            }
        }
    }
}
