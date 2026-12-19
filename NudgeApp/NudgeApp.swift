import AppKit
import NudgeCore
import SettingsFeature
import SwiftUI

/// Nudge has no main window: the menu bar item and its panel are owned by `MenuBarPanelController`, and
/// Settings is the only scene. Closing any window leaves the app running; only Quit ends it.
@main
struct NudgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(viewModel: appDelegate.environment.settingsViewModel)
        }
        .commands {
            CommandGroup(before: .windowSize) {
                Button(String.localized("Close Window")) {
                    NSApplication.shared.sendAction(#selector(NSWindow.performClose(_:)), to: nil, from: nil)
                }
                .keyboardShortcut("w")
            }
        }
    }
}
