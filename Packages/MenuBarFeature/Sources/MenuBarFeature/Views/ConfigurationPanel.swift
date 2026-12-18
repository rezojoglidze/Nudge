import NudgeCore
import NudgeDesignSystem
import SwiftUI

/// Session length, mode, and movement settings.
struct ConfigurationPanel: View {
    @Bindable var viewModel: MenuBarViewModel

    private static let modePickerWidth: CGFloat = 176
    private static let stylePickerWidth: CGFloat = 136
    private static let sliderWidth: CGFloat = 116
    private static let distanceLabelWidth: CGFloat = 38

    var body: some View {
        Panel {
            durationRow
            durationDetailRow
            PanelDivider()
            PanelRow("Mode", systemImage: "switch.2") {
                SegmentedPicker("Mode", options: ActivityMode.allCases, selection: $viewModel.mode, text: \.shortTitle)
                    .frame(width: Self.modePickerWidth)
            }
            .disabled(viewModel.isSessionLocked)
            PanelDivider()
            styleRow
            PanelDivider()
            PanelRow("Distance", systemImage: "ruler") {
                Slider(value: $viewModel.distance, in: viewModel.distanceRange)
                    .controlSize(.small)
                    .frame(width: Self.sliderWidth)
                    .accessibilityLabel("Distance")
                    .accessibilityValue(viewModel.distanceLabel)
                Text(viewModel.distanceLabel)
                    .font(Typography.detail)
                    .foregroundStyle(.secondary)
                    .frame(width: Self.distanceLabelWidth, alignment: .trailing)
            }
            .disabled(!viewModel.distanceEnabled)
            PanelDivider()
            PanelRow("Only when idle", systemImage: "moon.zzz") {
                Toggle("Only when idle", isOn: $viewModel.onlyWhenIdle)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
            }
            .disabled(!viewModel.movementControlsEnabled)
        }
        .animation(Motion.smooth, value: viewModel.durationSelection)
    }

    private var durationRow: some View {
        PanelRow("Duration", systemImage: "timer") {
            Picker("Duration", selection: $viewModel.durationSelection) {
                ForEach(SessionLength.presets, id: \.self) { length in
                    Text(length.label).tag(MenuBarViewModel.DurationOption.preset(length))
                }
                Divider()
                Text("Custom").tag(MenuBarViewModel.DurationOption.custom)
                Text("Until a time").tag(MenuBarViewModel.DurationOption.untilTime)
                Divider()
                Text("Until stopped").tag(MenuBarViewModel.DurationOption.indefinite)
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .fixedSize()
        }
        .disabled(viewModel.isSessionLocked)
    }

    @ViewBuilder
    private var durationDetailRow: some View {
        switch viewModel.durationSelection {
        case .custom:
            PanelRow("Length", systemImage: "hourglass") {
                Stepper {
                    Text(viewModel.customDurationLabel)
                        .font(Typography.body)
                        .monospacedDigit()
                } onIncrement: {
                    viewModel.incrementCustomDuration()
                } onDecrement: {
                    viewModel.decrementCustomDuration()
                }
                .accessibilityLabel("Session length")
                .accessibilityValue(viewModel.customDurationLabel)
            }
            .disabled(viewModel.isSessionLocked)
            .transition(.opacity)
        case .untilTime:
            PanelRow("Ends at", systemImage: "clock") {
                DatePicker("Ends at", selection: $viewModel.untilTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.stepperField)
                    .labelsHidden()
            }
            .disabled(viewModel.isSessionLocked)
            .transition(.opacity)
        case .preset, .indefinite:
            EmptyView()
        }
    }

    private var styleRow: some View {
        PanelRow("Style", systemImage: "scribble.variable") {
            SegmentedPicker(
                "Movement style",
                options: MovementStyle.allCases,
                selection: $viewModel.style,
                accessibilityName: \.title
            ) { style in
                Image(systemName: style.symbolName)
            }
            .frame(width: Self.stylePickerWidth)
            Button {
                Task { await viewModel.previewMovement() }
            } label: {
                Image(systemName: "play.circle")
            }
            .buttonStyle(QuietButtonStyle())
            .disabled(viewModel.isMoving)
            .help("Preview movement")
            .accessibilityLabel("Preview movement")
        }
        .disabled(!viewModel.movementControlsEnabled)
    }
}
