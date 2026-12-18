import MenuBarFeature
import SettingsFeature
import SwiftUI

@main
struct NudgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(viewModel: appDelegate.environment.menuBarViewModel)
        } label: {
            MenuBarLabel(model: appDelegate.environment.statusItemModel)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(viewModel: appDelegate.environment.settingsViewModel)
        }
    }
}
