import AppKit
import SwiftUI

/// Lets the sidebar run under a transparent title bar, so the window controls sit on it, and brings the
/// window in front of other apps' windows whenever Settings is opened.
struct SettingsWindowChrome: NSViewRepresentable {
    let frontRequest: Int

    func makeNSView(context: Context) -> ChromeView {
        ChromeView()
    }

    func updateNSView(_ view: ChromeView, context: Context) {
        guard view.handledRequest != frontRequest else { return }
        view.handledRequest = frontRequest
        view.bringWindowToFront()
    }

    final class ChromeView: NSView {
        var handledRequest = 0
        /// The first request arrives before SwiftUI has put the view in its window.
        private var isFrontPending = false
        private var titleBarObservation: NSKeyValueObservation?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            titleBarObservation = nil
            guard let window else { return }
            window.styleMask.insert(.fullSizeContentView)
            window.titleVisibility = .hidden
            window.toolbar = nil
            // The Settings scene turns the title bar opaque again after this, which covers the top of the
            // page title, so keep it transparent whenever it changes.
            titleBarObservation = window.observe(\.titlebarAppearsTransparent, options: [.initial]) { window, _ in
                MainActor.assumeIsolated {
                    if !window.titlebarAppearsTransparent {
                        window.titlebarAppearsTransparent = true
                    }
                }
            }
            if isFrontPending {
                bringWindowToFront()
            }
        }

        /// Runs after SwiftUI has ordered the window, so this ordering is the one that sticks.
        /// `orderFrontRegardless` puts it above other apps even when macOS doesn't activate Nudge.
        func bringWindowToFront() {
            guard window != nil else {
                isFrontPending = true
                return
            }
            isFrontPending = false
            DispatchQueue.main.async { [weak self] in
                guard let window = self?.window else { return }
                NSApplication.shared.activate()
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
            }
        }
    }
}
