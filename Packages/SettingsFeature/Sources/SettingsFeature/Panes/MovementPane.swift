import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct MovementPane: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Bumped when a distance drag ends, so the illustration plays the new path once.
    @State private var replays = 0

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing) {
            VStack(alignment: .leading, spacing: Spacing.medium - 1) {
                OrbitCard(
                    style: viewModel.style,
                    distance: viewModel.distancePoints,
                    height: Metrics.orbitHeightLarge,
                    replayToken: replays
                ) {
                    OrbitCaption(style: viewModel.style, distanceLabel: viewModel.travelLabel, titleFont: Typography.movementTitleLarge) {
                        pointerTest
                    }
                }
                MovementStylePicker(selection: $viewModel.style)
                Panel {
                    if viewModel.distanceEnabled {
                        PanelRow(.localized("Distance"), minHeight: Metrics.settingsRowHeight) {
                            DistanceSlider(value: $viewModel.distance, in: viewModel.distanceRange, label: viewModel.distanceLabel) {
                                replays &+= 1
                            }
                        }
                    } else {
                        PanelRow(
                            .localized("Distance"),
                            detail: .localized("Subtle always moves 1 point. Your distance is kept for the other paths."),
                            minHeight: Metrics.settingsRowHeight
                        ) {
                            Text(viewModel.travelLabel)
                                .font(Typography.numeric)
                                .foregroundStyle(Palette.secondaryText)
                        }
                    }
                }
                if let error = viewModel.pointerTestError {
                    Footnote(error, tone: .critical)
                        .transition(.opacity)
                }
                if let note = viewModel.movementNote {
                    Footnote(note)
                }
            }
            SettingsSection(.localized("Timing")) {
                Panel {
                    interval
                    PanelDivider()
                    ToggleRow(
                        .localized("Only when idle"),
                        detail: .localized("Wait while you use the keyboard, mouse or trackpad."),
                        minHeight: Metrics.settingsRowHeight,
                        isOn: $viewModel.onlyWhenIdle
                    )
                    if viewModel.onlyWhenIdle {
                        PanelDivider()
                        PanelRow(.localized("Start after"), minHeight: Metrics.settingsRowHeight) {
                            ValueMenu(.localized("Start after"), value: viewModel.idleThresholdLabel) {
                                Picker(String.localized("Start after"), selection: $viewModel.idleThreshold) {
                                    ForEach(viewModel.idleThresholdOptions, id: \.self) { threshold in
                                        Text(DurationText.spoken(threshold.duration)).tag(threshold)
                                    }
                                }
                                .pickerStyle(.inline)
                                .labelsHidden()
                            }
                        }
                        .transition(.reveal(reduceMotion: reduceMotion))
                    }
                }
                if let error = viewModel.intervalError {
                    Footnote(error, tone: .critical)
                        .transition(.opacity)
                }
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.onlyWhenIdle)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.intervalChoice)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.distanceEnabled)
    }

    /// The real pointer test lives beside the path it tests. Without access it offers to get access.
    @ViewBuilder
    private var pointerTest: some View {
        if viewModel.isAccessibilityTrusted {
            Button {
                Task { await viewModel.previewMovement() }
            } label: {
                OrbitLinkLabel(.localized("Test real pointer"), systemImage: "cursorarrow.rays")
            }
            .buttonStyle(OrbitCopyButtonStyle())
            .disabled(viewModel.isPreviewing)
            .help(String.localized("Moves your real pointer once with this path, then puts it back"))
        } else {
            Button(action: viewModel.requestAccessibility) {
                OrbitLinkLabel(.localized("Allow pointer access"), systemImage: "hand.raised")
            }
            .buttonStyle(OrbitCopyButtonStyle())
            .help(String.localized("Opens System Settings so you can allow Accessibility access"))
        }
    }

    private var interval: some View {
        PanelRow(.localized("Interval"), minHeight: Metrics.settingsRowHeight) {
            HStack(spacing: Spacing.small) {
                if viewModel.intervalChoice == .custom {
                    TextField(String.localized("Seconds"), text: $viewModel.customIntervalText)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.center)
                        .font(Typography.numeric)
                        .frame(width: Metrics.intervalFieldWidth)
                        .accessibilityLabel(String.localized("Custom interval in seconds"))
                        .onDisappear(perform: viewModel.clearIntervalDraft)
                        .transition(.opacity)
                    Text(String.localized("sec"))
                        .font(Typography.label)
                        .foregroundStyle(Palette.secondaryText)
                }
                ValueMenu(.localized("Interval"), value: viewModel.intervalMenuTitle) {
                    Picker(String.localized("Interval"), selection: $viewModel.intervalChoice) {
                        ForEach(viewModel.intervalChoices, id: \.self) { choice in
                            Text(viewModel.title(for: choice)).tag(choice)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
        }
    }
}
