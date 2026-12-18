import AppKit
import SwiftUI

/// SwiftUI can retain a closed menu extra or Settings scene without calling onDisappear.
public struct WindowVisibilityReader: NSViewRepresentable {
    private let onChange: @MainActor (Bool) -> Void

    public init(onChange: @escaping @MainActor (Bool) -> Void) {
        self.onChange = onChange
    }

    public func makeNSView(context: Context) -> VisibilityTrackingView {
        let view = VisibilityTrackingView()
        view.onChange = onChange
        return view
    }

    public func updateNSView(_ view: VisibilityTrackingView, context: Context) {
        view.onChange = onChange
    }

    public final class VisibilityTrackingView: NSView {
        var onChange: (@MainActor (Bool) -> Void)?

        public override func viewWillMove(toWindow newWindow: NSWindow?) {
            NotificationCenter.default.removeObserver(self)
            super.viewWillMove(toWindow: newWindow)
        }

        public override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window {
                NotificationCenter.default.addObserver(
                    self, selector: #selector(reportVisibility),
                    name: NSWindow.didChangeOcclusionStateNotification, object: window
                )
            }
            reportVisibility()
        }

        @objc private func reportVisibility() {
            onChange?(window?.occlusionState.contains(.visible) ?? false)
        }
    }
}
