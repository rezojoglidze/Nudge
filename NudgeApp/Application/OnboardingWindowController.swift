import AppKit
import NudgeCore
import OnboardingFeature
import SwiftUI

/// Presents the first-launch flow in its own window, independent of any SwiftUI scene, so it can
/// appear at launch even though Nudge has no main window.
@MainActor
final class OnboardingWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var viewModel: OnboardingViewModel?
    private var onClose: (@MainActor () -> Void)?

    func show(viewModel: OnboardingViewModel, onClose: @escaping @MainActor () -> Void) {
        self.viewModel = viewModel
        self.onClose = onClose
        viewModel.onPermissionGranted = { [weak self] in self?.bringToFront() }
        if window == nil {
            window = makeWindow(rootView: OnboardingView(viewModel: viewModel))
        }
        bringToFront()
        viewModel.setVisible(true)
    }

    var isShowing: Bool { window?.isVisible ?? false }

    func dismiss() {
        guard let window else { return }
        onClose = nil
        window.close()
    }

    func windowWillClose(_ notification: Notification) {
        let onClose = onClose
        self.onClose = nil
        viewModel?.setVisible(false)
        viewModel = nil
        window = nil
        onClose?()
    }

    func bringToFront() {
        NSApplication.shared.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    private func makeWindow(rootView: OnboardingView) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: rootView))
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.title = .localized("Welcome to Nudge")
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }
}
