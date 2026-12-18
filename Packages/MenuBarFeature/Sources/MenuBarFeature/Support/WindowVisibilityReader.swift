import AppKit
import SwiftUI

/// Reports whether the hosting window is on screen. Used to stop per-second updates while the
/// menu bar panel is closed.
struct WindowVisibilityReader: NSViewRepresentable {
    let onChange: @MainActor (Bool) -> Void

    func makeNSView(context: Context) -> VisibilityTrackingView {
        let view = VisibilityTrackingView()
        view.onChange = onChange
        return view
    }

    func updateNSView(_ view: VisibilityTrackingView, context: Context) {
        view.onChange = onChange
    }

    final class VisibilityTrackingView: NSView {
        var onChange: (@MainActor (Bool) -> Void)?
        private var observer: (any NSObjectProtocol)?

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            if let observer {
                NotificationCenter.default.removeObserver(observer)
            }
            observer = nil
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else {
                onChange?(false)
                return
            }
            observer = NotificationCenter.default.addObserver(
                forName: NSWindow.didChangeOcclusionStateNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.reportVisibility() }
            }
            reportVisibility()
        }

        private func reportVisibility() {
            onChange?(window?.occlusionState.contains(.visible) ?? false)
        }
    }
}
