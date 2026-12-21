import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()
    private var isHandingOff = false

    /// A second copy hands over to the one already running before it creates an icon, a shortcut or any
    /// connection to Firebase.
    func applicationWillFinishLaunching(_ notification: Notification) {
        guard environment.isAnotherCopyRunning else {
            environment.configureServices()
            return
        }
        isHandingOff = true
        environment.showPanelInRunningCopy()
        Task { @MainActor in NSApplication.shared.terminate(nil) }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !isHandingOff else { return }
        environment.launch()
    }

    /// Nudge lives in the menu bar: closing Settings or the welcome window must not quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// Opening Nudge again from Finder, Spotlight or the Dock folder reaches this copy.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !isHandingOff {
            environment.reopen()
        }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard !isHandingOff else { return }
        environment.terminate()
    }
}
