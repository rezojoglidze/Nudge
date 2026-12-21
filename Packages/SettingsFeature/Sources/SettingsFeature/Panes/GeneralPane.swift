import NudgeCore
import NudgeDesignSystem
import SwiftUI

struct GeneralPane: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing) {
            SettingsSection(.localized("Language")) {
                SegmentedPicker(.localized("Language"), options: AppLanguage.allCases, selection: $viewModel.language, text: \.nativeName)
                Footnote(.localized("Changes apply right away, everywhere in Nudge."))
            }
            SettingsSection(.localized("When Nudge opens")) {
                Panel {
                    ToggleRow(.localized("Launch at login"), minHeight: Metrics.settingsRowHeight, isOn: $viewModel.launchesAtLogin)
                    if viewModel.launchAtLoginStatus == .requiresApproval {
                        PanelDivider()
                        PanelRow(.localized("Waiting for approval"), detail: .localized("Allow Nudge in Login Items to finish setup."), minHeight: Metrics.settingsRowHeight) {
                            Button(String.localized("Open Login Items…"), action: viewModel.openLoginItemsSettings)
                                .buttonStyle(MicroButtonStyle())
                        }
                    }
                    PanelDivider()
                    ToggleRow(
                        .localized("Use last configuration"),
                        detail: .localized("Reopen with your previous mode, path, interval and duration."),
                        minHeight: Metrics.settingsRowHeight,
                        isOn: $viewModel.remembersConfiguration
                    )
                }
                if let error = viewModel.launchAtLoginError {
                    Footnote(error, tone: .critical)
                }
            }
            SettingsSection(.localized("Notifications")) {
                Panel {
                    ToggleRow(.localized("Notify when a session ends"), minHeight: Metrics.settingsRowHeight, isOn: $viewModel.notifiesOnCompletion)
                }
            }
            if viewModel.isAnalyticsAvailable {
                SettingsSection(.localized("Usage statistics")) {
                    Panel {
                        ToggleRow(
                            .localized("Share anonymous usage statistics"),
                            detail: .localized("Session length, mode and app version, sent to Google Analytics for Firebase. Never what you type, where the pointer is, or which apps you use."),
                            minHeight: Metrics.settingsRowHeight,
                            isOn: $viewModel.sharesAnalytics
                        )
                    }
                }
            }
            SettingsSection(.localized("Permissions")) {
                Panel {
                    PanelRow(
                        .localized("Accessibility"),
                        detail: .localized("Required for pointer movement only."),
                        systemImage: "accessibility",
                        minHeight: Metrics.settingsRowHeight + Spacing.small
                    ) {
                        if viewModel.isAccessibilityTrusted {
                            Label(String.localized("Allowed"), systemImage: "checkmark.circle")
                                .font(Typography.labelEmphasized)
                                .foregroundStyle(Palette.accent)
                                .transition(.opacity)
                        } else {
                            Button(String.localized("Allow Access…"), action: viewModel.requestAccessibility)
                                .buttonStyle(MicroButtonStyle())
                                .transition(.opacity)
                        }
                    }
                }
                if !viewModel.isAccessibilityTrusted {
                    Callout(
                        .warning,
                        title: .localized("Nudge can’t move the pointer yet"),
                        message: .localized("Turn on Nudge in System Settings → Privacy & Security → Accessibility, then come back. Awake works without it."),
                        systemImage: "hand.raised.fill"
                    )
                    .transition(.reveal(reduceMotion: reduceMotion))
                }
            }
        }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.isAccessibilityTrusted)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.reveal), value: viewModel.launchAtLoginStatus)
    }
}
