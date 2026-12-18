import NudgeCore
import NudgeDesignSystem
import SwiftUI

/// "Move every" and "Duration" side by side, with the inline editors their custom choices need.
struct TimingPair: View {
    let viewModel: MenuBarViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.small) {
                IntervalTile(viewModel: viewModel)
                PairTile("Duration", systemImage: "timer", value: viewModel.durationValueLabel) {
                    DurationChoices(viewModel: viewModel)
                }
            }
            IntervalEditor(viewModel: viewModel)
            DurationEditor(viewModel: viewModel)
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.showsCustomIntervalEditor)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.durationSelection)
    }
}

struct IntervalTile: View {
    @Bindable var viewModel: MenuBarViewModel

    var body: some View {
        PairTile("Move every", systemImage: "clock", value: viewModel.intervalValueLabel) {
            Picker("Move every", selection: $viewModel.intervalSelection) {
                ForEach(MovementInterval.presets, id: \.self) { interval in
                    Text(interval.valueLabel).tag(MenuBarViewModel.IntervalOption.preset(interval))
                }
                Divider()
                Text(viewModel.label(for: .custom)).tag(MenuBarViewModel.IntervalOption.custom)
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
    }
}

/// The seconds field for a custom interval, or a link back to it once it's set.
struct IntervalEditor: View {
    @Bindable var viewModel: MenuBarViewModel
    @FocusState private var isFieldFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if viewModel.showsCustomIntervalEditor {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                HStack(spacing: Spacing.small) {
                    Text("Every")
                        .font(Typography.label)
                    TextField("Seconds", text: $viewModel.customIntervalText)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.center)
                        .font(Typography.numeric)
                        .frame(width: Metrics.intervalFieldWidth)
                        .focused($isFieldFocused)
                        .onSubmit(viewModel.finishEditingInterval)
                        .accessibilityLabel("Custom interval in seconds")
                    Stepper("Custom interval", onIncrement: viewModel.incrementCustomInterval, onDecrement: viewModel.decrementCustomInterval)
                        .labelsHidden()
                    Text("sec")
                        .font(Typography.label)
                        .foregroundStyle(Palette.secondaryText)
                    Spacer(minLength: Spacing.small)
                    Button("Done", action: viewModel.finishEditingInterval)
                        .buttonStyle(MicroButtonStyle())
                }
                .padding(.horizontal, Spacing.xSmall)
                if let error = viewModel.intervalError {
                    Footnote(error, tone: .critical)
                        .transition(.opacity)
                }
            }
            .transition(.reveal(reduceMotion: reduceMotion))
            .onAppear { isFieldFocused = true }
        } else if viewModel.showsEditIntervalLink {
            Button("Edit interval", action: viewModel.editCustomInterval)
                .buttonStyle(TextActionButtonStyle())
                .padding(.leading, Spacing.xSmall - Spacing.small)
                .transition(.opacity)
        }
    }
}

struct DurationChoices: View {
    @Bindable var viewModel: MenuBarViewModel

    var body: some View {
        Picker("Duration", selection: $viewModel.durationSelection) {
            ForEach(SessionLength.presets, id: \.self) { length in
                Text(length.label).tag(MenuBarViewModel.DurationOption.preset(length))
            }
            Divider()
            Text("Custom length…").tag(MenuBarViewModel.DurationOption.custom)
            Text("Until a time…").tag(MenuBarViewModel.DurationOption.untilTime)
            Divider()
            Text("Until stopped").tag(MenuBarViewModel.DurationOption.indefinite)
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }
}

/// The trailing duration value used where there's no pair, in Awake.
struct DurationMenu: View {
    let viewModel: MenuBarViewModel

    var body: some View {
        ValueMenu("Duration", value: viewModel.durationValueLabel) {
            DurationChoices(viewModel: viewModel)
        }
    }
}

/// A custom length steps in sensible increments; "Until a time" takes a clock time.
struct DurationEditor: View {
    @Bindable var viewModel: MenuBarViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch viewModel.durationSelection {
        case .custom:
            HStack(spacing: Spacing.small) {
                Text("Length")
                    .font(Typography.label)
                Spacer(minLength: Spacing.small)
                Text(viewModel.customDurationLabel)
                    .font(Typography.numeric)
                    .foregroundStyle(Palette.titleText)
                    .contentTransition(.numericText())
                Stepper("Session length", onIncrement: viewModel.incrementCustomDuration, onDecrement: viewModel.decrementCustomDuration)
                    .labelsHidden()
                    .accessibilityValue(viewModel.customDurationLabel)
            }
            .padding(.horizontal, Spacing.xSmall)
            .frame(minHeight: Metrics.compactRowHeight)
            .transition(.reveal(reduceMotion: reduceMotion))
        case .untilTime:
            HStack(spacing: Spacing.small) {
                Text("Ends at")
                    .font(Typography.label)
                Spacer(minLength: Spacing.small)
                DatePicker("Ends at", selection: $viewModel.untilTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.stepperField)
                    .labelsHidden()
            }
            .padding(.horizontal, Spacing.xSmall)
            .frame(minHeight: Metrics.compactRowHeight)
            .transition(.reveal(reduceMotion: reduceMotion))
        case .preset, .indefinite:
            EmptyView()
        }
    }
}

/// "Only when idle" and, when it's on, how long to wait. The wait is kept while hidden.
struct IdleRows: View {
    @Bindable var viewModel: MenuBarViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            ToggleRow("Only when idle", isOn: $viewModel.onlyWhenIdle)
                .help("Wait until the keyboard, mouse and trackpad are idle before nudging")
            if viewModel.onlyWhenIdle {
                PanelDivider()
                PanelRow("Start after") {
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
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.onlyWhenIdle)
    }
}
