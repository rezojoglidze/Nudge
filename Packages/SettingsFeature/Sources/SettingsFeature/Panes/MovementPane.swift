import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct MovementPane: View {
    @Bindable var viewModel: SettingsViewModel

    private static let secondsFieldWidth: CGFloat = 64
    private static let sliderWidth: CGFloat = 180

    var body: some View {
        SettingsForm {
            Section {
                Picker("Interval", selection: $viewModel.intervalChoice) {
                    ForEach(viewModel.intervalChoices, id: \.self) { choice in
                        Text(viewModel.title(for: choice)).tag(choice)
                    }
                }
                if viewModel.intervalChoice == .custom {
                    LabeledContent("Custom interval") {
                        HStack(spacing: Spacing.small) {
                            TextField("Seconds", value: $viewModel.customIntervalSeconds, format: .number)
                                .multilineTextAlignment(.trailing)
                                .frame(width: Self.secondsFieldWidth)
                                .labelsHidden()
                            Text("seconds")
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let error = viewModel.intervalError {
                        Text(error)
                            .font(Typography.caption)
                            .foregroundStyle(Palette.critical)
                    }
                }
                Picker("Style", selection: $viewModel.style) {
                    ForEach(MovementStyle.allCases, id: \.self) { style in
                        Label(style.title, systemImage: style.symbolName).tag(style)
                    }
                }
                LabeledContent("Distance") {
                    HStack(spacing: Spacing.small) {
                        Slider(value: $viewModel.distance, in: viewModel.distanceRange)
                            .frame(width: Self.sliderWidth)
                            .accessibilityLabel("Distance")
                            .accessibilityValue(viewModel.distanceLabel)
                        Text(viewModel.distanceLabel)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                .disabled(!viewModel.distanceEnabled)
                LabeledContent {
                    Button("Preview Movement") {
                        Task { await viewModel.previewMovement() }
                    }
                    .disabled(viewModel.isPreviewing)
                } label: {
                    Text("Preview")
                    SettingFootnote("Moves the pointer once with these settings.")
                }
            }
            Section("Idle Detection") {
                Toggle(isOn: $viewModel.onlyWhenIdle) {
                    Text("Only when idle")
                    SettingFootnote("Never moves the pointer while you’re using the mouse, trackpad, or keyboard.")
                }
                Picker("Start after", selection: $viewModel.idleThreshold) {
                    ForEach(viewModel.idleThresholdOptions, id: \.self) { threshold in
                        Text("\(threshold.label) of inactivity").tag(threshold)
                    }
                }
                .disabled(!viewModel.onlyWhenIdle)
            }
        }
    }
}
