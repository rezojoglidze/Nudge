import NudgeDesignSystem
import SwiftUI

struct IntervalSection: View {
    @Bindable var viewModel: MenuBarViewModel

    var body: some View {
        VStack(spacing: Spacing.small) {
            SectionHeader("Interval")
            SegmentedPicker(
                "Interval",
                options: viewModel.intervalOptions,
                selection: $viewModel.intervalSelection,
                accessibilityName: viewModel.accessibilityName(for:)
            ) { option in
                Text(viewModel.label(for: option))
            }
            if viewModel.intervalSelection == .custom {
                Panel {
                    PanelRow("Custom interval", systemImage: "repeat") {
                        Stepper {
                            Text(viewModel.customIntervalLabel)
                                .font(Typography.body)
                                .monospacedDigit()
                        } onIncrement: {
                            viewModel.incrementCustomInterval()
                        } onDecrement: {
                            viewModel.decrementCustomInterval()
                        }
                        .accessibilityLabel("Custom interval")
                        .accessibilityValue(viewModel.customIntervalLabel)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .disabled(!viewModel.movementControlsEnabled)
        .animation(Motion.smooth, value: viewModel.intervalSelection == .custom)
    }
}
