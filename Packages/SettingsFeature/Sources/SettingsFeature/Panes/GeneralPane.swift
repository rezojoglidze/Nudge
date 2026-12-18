import NudgeDesignSystem
import SwiftUI

struct GeneralPane: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        SettingsForm {
            Section {
                Toggle("Launch at login", isOn: $viewModel.launchesAtLogin)
                if viewModel.launchAtLoginStatus == .requiresApproval {
                    LabeledContent {
                        Button("Open Login Items…", action: viewModel.openLoginItemsSettings)
                    } label: {
                        SettingFootnote("Allow Nudge in System Settings to finish turning this on.")
                    }
                }
                if let error = viewModel.launchAtLoginError {
                    Text(error)
                        .font(Typography.caption)
                        .foregroundStyle(Palette.critical)
                }
                Toggle("Notify when a session ends", isOn: $viewModel.notifiesOnCompletion)
                Toggle(isOn: $viewModel.remembersConfiguration) {
                    Text("Remember last configuration")
                    SettingFootnote("Restores interval, duration, mode, and movement at launch.")
                }
            }
            Section("Permissions") {
                LabeledContent {
                    if viewModel.isAccessibilityTrusted {
                        Label("Allowed", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(Palette.accent)
                    } else {
                        Button("Allow Access…", action: viewModel.requestAccessibility)
                    }
                } label: {
                    Text("Accessibility")
                    SettingFootnote("Needed to move the pointer. Keep awake works without it.")
                }
            }
        }
    }
}
