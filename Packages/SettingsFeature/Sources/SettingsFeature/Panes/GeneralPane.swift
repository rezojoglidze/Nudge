import NudgeDesignSystem
import SwiftUI

struct GeneralPane: View {
    @Bindable var viewModel: SettingsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: SettingsLayout.sectionSpacing) {
            SettingsSection("When Nudge opens") {
                Panel {
                    ToggleRow("Launch at login", minHeight: Metrics.settingsRowHeight, isOn: $viewModel.launchesAtLogin)
                    if viewModel.launchAtLoginStatus == .requiresApproval {
                        PanelDivider()
                        PanelRow("Waiting for approval", detail: "Allow Nudge in Login Items to finish setup.", minHeight: Metrics.settingsRowHeight) {
                            Button("Open Login Items…", action: viewModel.openLoginItemsSettings)
                                .buttonStyle(MicroButtonStyle())
                        }
                    }
                    PanelDivider()
                    ToggleRow(
                        "Use last configuration",
                        detail: "Reopen with your previous mode, path, interval and duration.",
                        minHeight: Metrics.settingsRowHeight,
                        isOn: $viewModel.remembersConfiguration
                    )
                }
                if let error = viewModel.launchAtLoginError {
                    Footnote(error, tone: .critical)
                }
            }
            SettingsSection("Notifications") {
                Panel {
                    ToggleRow("Notify when a session ends", minHeight: Metrics.settingsRowHeight, isOn: $viewModel.notifiesOnCompletion)
                }
            }
            SettingsSection("Permissions") {
                Panel {
                    PanelRow(
                        "Accessibility",
                        detail: "Required for pointer movement only.",
                        systemImage: "accessibility",
                        minHeight: Metrics.settingsRowHeight + Spacing.small
                    ) {
                        if viewModel.isAccessibilityTrusted {
                            Label("Allowed", systemImage: "checkmark.circle")
                                .font(Typography.labelEmphasized)
                                .foregroundStyle(Palette.accent)
                                .transition(.opacity)
                        } else {
                            Button("Allow Access…", action: viewModel.requestAccessibility)
                                .buttonStyle(MicroButtonStyle())
                                .transition(.opacity)
                        }
                    }
                }
                if !viewModel.isAccessibilityTrusted {
                    Callout(
                        .warning,
                        title: "Nudge can’t move the pointer yet",
                        message: "Turn on Nudge in System Settings → Privacy & Security → Accessibility, then come back. Awake works without it.",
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
