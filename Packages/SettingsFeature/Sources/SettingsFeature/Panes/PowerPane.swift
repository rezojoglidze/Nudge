import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct PowerPane: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing) {
            SettingsSection("Session mode") {
                ModePicker(selection: $viewModel.mode)
                    .disabled(viewModel.isSessionActive)
                Footnote(viewModel.modeNote)
                if viewModel.showsSleepOptions {
                    Panel {
                        ToggleRow(
                            "Keep Mac awake",
                            detail: "Prevents idle sleep while a session runs.",
                            minHeight: Metrics.settingsRowHeight,
                            isOn: $viewModel.preventSystemSleep
                        )
                        .disabled(!viewModel.canTurnOffSystemSleep)
                        PanelDivider()
                        ToggleRow(
                            "Keep display on",
                            detail: "When off, the Mac stays awake but its screen can sleep.",
                            minHeight: Metrics.settingsRowHeight,
                            isOn: $viewModel.preventDisplaySleep
                        )
                        .disabled(!viewModel.canTurnOffDisplaySleep)
                    }
                    .padding(.top, Spacing.xSmall)
                    .transition(.reveal(reduceMotion: reduceMotion))
                    if viewModel.isSleepOptionLocked {
                        Footnote("One option always stays on, so a session can keep your Mac awake.")
                    }
                }
            }
            SettingsSection("Pause automatically") {
                Panel {
                    ToggleRow("When the screen locks", minHeight: Metrics.settingsRowHeight, isOn: $viewModel.pauseWhenScreenLocked)
                    PanelDivider()
                    ToggleRow("When on battery power", minHeight: Metrics.settingsRowHeight, isOn: $viewModel.pauseOnBatteryPower)
                    if viewModel.showsLowBatteryRule {
                        PanelDivider()
                        ToggleRow("When the battery is low", minHeight: Metrics.settingsRowHeight, isOn: $viewModel.pauseOnLowBattery)
                            .transition(.reveal(reduceMotion: reduceMotion))
                    }
                    if viewModel.showsLowBatteryThreshold {
                        PanelDivider()
                        PanelRow("Battery threshold", minHeight: Metrics.settingsRowHeight) {
                            ValueMenu("Battery threshold", value: "\(viewModel.lowBatteryThreshold)%") {
                                Picker("Battery threshold", selection: $viewModel.lowBatteryThreshold) {
                                    ForEach(viewModel.lowBatteryThresholdOptions, id: \.self) { percent in
                                        Text("\(percent)%").tag(percent)
                                    }
                                }
                                .pickerStyle(.inline)
                                .labelsHidden()
                            }
                        }
                        .transition(.reveal(reduceMotion: reduceMotion))
                    }
                }
                if !viewModel.showsLowBatteryRule {
                    Footnote("Pausing on battery power covers a low battery too. Your threshold is kept.")
                }
            }
            Callout(message: viewModel.powerStatus, systemImage: "waveform.path.ecg")
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.showsSleepOptions)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.showsLowBatteryRule)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.showsLowBatteryThreshold)
    }
}
