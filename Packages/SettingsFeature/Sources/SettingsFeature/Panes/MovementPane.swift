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
                        PanelRow("Distance", minHeight: Metrics.settingsRowHeight) {
                            DistanceSlider(value: $viewModel.distance, in: viewModel.distanceRange, label: viewModel.distanceLabel) {
                                replays &+= 1
                            }
                        }
                    } else {
                        PanelRow(
                            "Distance",
                            detail: "Subtle always moves 1 point. Your distance is kept for the other paths.",
                            minHeight: Metrics.settingsRowHeight
                        ) {
                            Text("1 pt")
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
            SettingsSection("Timing") {
                Panel {
                    interval
                    PanelDivider()
                    ToggleRow(
                        "Only when idle",
                        detail: "Wait while you use the keyboard, mouse or trackpad.",
                        minHeight: Metrics.settingsRowHeight,
                        isOn: $viewModel.onlyWhenIdle
                    )
                    if viewModel.onlyWhenIdle {
                        PanelDivider()
                        PanelRow("Start after", minHeight: Metrics.settingsRowHeight) {
                            ValueMenu("Start after", value: viewModel.idleThresholdLabel) {
                                Picker("Start after", selection: $viewModel.idleThreshold) {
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
                OrbitLinkLabel("Test real pointer", systemImage: "cursorarrow.rays")
            }
            .buttonStyle(OrbitCopyButtonStyle())
            .disabled(viewModel.isPreviewing)
            .help("Moves your real pointer once with this path, then puts it back")
        } else {
            Button(action: viewModel.requestAccessibility) {
                OrbitLinkLabel("Allow pointer access", systemImage: "hand.raised")
            }
            .buttonStyle(OrbitCopyButtonStyle())
            .help("Opens System Settings so you can allow Accessibility access")
        }
    }

    private var interval: some View {
        PanelRow("Interval", minHeight: Metrics.settingsRowHeight) {
            HStack(spacing: Spacing.small) {
                if viewModel.intervalChoice == .custom {
                    TextField("Seconds", text: $viewModel.customIntervalText)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.center)
                        .font(Typography.numeric)
                        .frame(width: Metrics.intervalFieldWidth)
                        .accessibilityLabel("Custom interval in seconds")
                        .onDisappear(perform: viewModel.clearIntervalDraft)
                        .transition(.opacity)
                    Text("sec")
                        .font(Typography.label)
                        .foregroundStyle(Palette.secondaryText)
                }
                ValueMenu("Interval", value: viewModel.intervalMenuTitle) {
                    Picker("Interval", selection: $viewModel.intervalChoice) {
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
