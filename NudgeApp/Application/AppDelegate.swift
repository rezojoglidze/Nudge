import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let environment = AppEnvironment()

    func applicationDidFinishLaunching(_ notification: Notification) {
        environment.launch()
    }

    func applicationWillTerminate(_ notification: Notification) {
        environment.terminate()
    }
}
