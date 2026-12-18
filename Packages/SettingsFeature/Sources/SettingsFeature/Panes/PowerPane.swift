import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct PowerPane: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        SettingsForm {
            Section {
                Picker("Mode", selection: $viewModel.mode) {
                    ForEach(ActivityMode.allCases, id: \.self) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.radioGroup)
                .disabled(viewModel.isSessionActive)
            } footer: {
                SettingFootnote(viewModel.isSessionActive
                    ? "Changes apply to the next session."
                    : "Moving the pointer keeps apps from marking you away. Keeping awake stops idle sleep.")
            }
            Section {
                Toggle(isOn: $viewModel.preventSystemSleep) {
                    Text("Keep Mac awake")
                    SettingFootnote("Prevents idle system sleep.")
                }
                .disabled(viewModel.preventSystemSleep && !viewModel.canTurnOffSystemSleep)
                Toggle(isOn: $viewModel.preventDisplaySleep) {
                    Text("Prevent display sleep")
                    SettingFootnote("Keeps the screen on, which also prevents the screen saver.")
                }
                .disabled(viewModel.preventDisplaySleep && !viewModel.canTurnOffDisplaySleep)
            } header: {
                Text("Keep Awake")
            } footer: {
                SettingFootnote("Used when the mode keeps your Mac awake. Closing the lid or choosing Sleep still sleeps the Mac.")
            }
            Section("Pause Automatically") {
                Toggle("When the screen is locked", isOn: $viewModel.pauseWhenScreenLocked)
                Toggle("When the battery is low", isOn: $viewModel.pauseOnLowBattery)
                Picker("Low battery level", selection: $viewModel.lowBatteryThreshold) {
                    ForEach(viewModel.lowBatteryThresholdOptions, id: \.self) { percent in
                        Text("\(percent)%").tag(percent)
                    }
                }
                .disabled(!viewModel.pauseOnLowBattery)
                Toggle("When on battery power", isOn: $viewModel.pauseOnBatteryPower)
            }
        }
    }
}
