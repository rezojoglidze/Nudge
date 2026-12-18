import NudgeDesignSystem
import SwiftUI

struct ShortcutsPane: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        SettingsForm {
            Section {
                LabeledContent {
                    ShortcutRecorder(
                        shortcut: viewModel.shortcut,
                        onChange: viewModel.setShortcut,
                        onRecordingChange: { viewModel.shortcutRecordingDidChange(isRecording: $0) }
                    )
                } label: {
                    Text("Start or pause")
                    SettingFootnote("Works from any app.")
                }
                if let error = viewModel.shortcutError {
                    Text(error)
                        .font(Typography.caption)
                        .foregroundStyle(Palette.critical)
                } else if viewModel.isShortcutUnavailable {
                    Text("This shortcut is in use by another app. Choose a different one.")
                        .font(Typography.caption)
                        .foregroundStyle(Palette.caution)
                }
            } footer: {
                SettingFootnote("Nudge listens only for this key combination; nothing else you type is seen.")
            }
            Section {
                Button("Restore Default Shortcut", action: viewModel.restoreDefaultShortcut)
                    .disabled(viewModel.isDefaultShortcut)
            }
        }
    }
}
