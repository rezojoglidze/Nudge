import AppKit
import NudgeDesignSystem
import Observation
import SwiftUI

/// Owns Nudge's status item and its panel for the whole life of the app, so there is exactly one icon.
/// Clicking the icon toggles the panel; clicking anywhere else, Escape or ⌘W closes it. Closing the
/// panel never quits the app or touches a session.
///
/// SwiftUI's `MenuBarExtra` can't be opened from code, which the first launch and reopening Nudge from
/// Finder or Spotlight need, so the item and panel use AppKit directly.
@MainActor
public final class MenuBarPanelController: NSObject, NSWindowDelegate {
    private let statusItem: NSStatusItem
    private let statusModel: StatusItemModel
    private let panel: MenuBarPanel
    private let hostingView: PanelHostingView
    private var anchor: CGPoint?
    private var isResizeScheduled = false
    private var outsideClickMonitor: Any?
    private var dismissedAt: Date?

    /// A click on the icon can first take focus from the panel and then toggle it; treat both as one.
    private static let toggleDebounce: TimeInterval = 0.3

    public init(viewModel: MenuBarViewModel, statusModel: StatusItemModel) {
        self.statusModel = statusModel
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.autosaveName = "Nudge"
        panel = MenuBarPanel()
        hostingView = PanelHostingView(rootView: MenuBarView(viewModel: viewModel))
        hostingView.sizingOptions = [.intrinsicContentSize]
        super.init()
        hostingView.onIdealSizeChange = { [weak self] in self?.scheduleResize() }
        panel.contentView = hostingView
        panel.delegate = self
        panel.onDismiss = { [weak self] in self?.closePanel() }
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePanel)
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
            button.imagePosition = .imageOnly
        }
        observeStatusModel()
    }

    public var isPanelShown: Bool { panel.isVisible }

    public func showPanel() {
        guard !panel.isVisible else {
            panel.makeKeyAndOrderFront(nil)
            return
        }
        anchor = panelAnchor()
        place(size: hostingView.fittingSize)
        panel.makeKeyAndOrderFront(nil)
        statusItem.button?.highlight(true)
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.dismiss() }
        }
    }

    public func closePanel() {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
        }
        outsideClickMonitor = nil
        statusItem.button?.highlight(false)
        guard panel.isVisible else { return }
        panel.orderOut(nil)
    }

    /// Removes the icon. Only for quitting.
    public func invalidate() {
        closePanel()
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    public func windowDidResignKey(_ notification: Notification) {
        dismiss()
    }

    @objc private func togglePanel() {
        if panel.isVisible {
            closePanel()
        } else if let dismissedAt, Date().timeIntervalSince(dismissedAt) < Self.toggleDebounce {
            self.dismissedAt = nil
        } else {
            showPanel()
        }
    }

    private func dismiss() {
        guard panel.isVisible else { return }
        dismissedAt = Date()
        closePanel()
    }

    /// Top center of the panel: under the icon, or at the top right of the screen if the icon is hidden.
    private func panelAnchor() -> CGPoint {
        if let button = statusItem.button, let window = button.window, window.isVisible {
            let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
            return CGPoint(x: frame.midX, y: window.frame.minY - Metrics.panelGap)
        }
        let visible = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? .zero
        return CGPoint(x: visible.maxX - Metrics.popoverWidth / 2 - Metrics.panelGap, y: visible.maxY - Metrics.panelGap)
    }

    /// Keeps the top edge under the menu bar as the content grows or shrinks, and the sides on screen.
    private func place(size: CGSize) {
        guard let anchor, size.width > 0, size.height > 0 else { return }
        let visible = NSScreen.screens.first { $0.frame.contains(CGPoint(x: anchor.x, y: anchor.y + Metrics.panelGap)) }?.visibleFrame
            ?? NSScreen.main?.visibleFrame ?? .zero
        let minX = visible.minX + Metrics.panelGap
        let maxX = max(minX, visible.maxX - Metrics.panelGap - size.width)
        let x = min(max(anchor.x - size.width / 2, minX), maxX)
        let frame = NSRect(x: x, y: anchor.y - size.height, width: size.width, height: size.height)
        guard frame != panel.frame else { return }
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()
    }

    /// Content changes arrive in bursts while rows animate; measure once after they settle.
    private func scheduleResize() {
        guard !isResizeScheduled else { return }
        isResizeScheduled = true
        Task { @MainActor [weak self] in
            guard let self else { return }
            isResizeScheduled = false
            place(size: hostingView.fittingSize)
        }
    }

    private func observeStatusModel() {
        withObservationTracking {
            statusItem.button?.image = statusModel.image
            statusItem.button?.setAccessibilityLabel(statusModel.accessibilityLabel)
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in self?.observeStatusModel() }
        }
    }
}

/// A borderless panel that can take the keyboard without activating the app, like a menu.
final class MenuBarPanel: NSPanel {
    var onDismiss: (() -> Void)?

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        title = "Nudge"
        isFloatingPanel = true
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = false
        animationBehavior = .utilityWindow
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Escape.
    override func cancelOperation(_ sender: Any?) {
        onDismiss?()
    }

    /// ⌘W. The panel has no close button, so close it directly instead of beeping.
    override func performClose(_ sender: Any?) {
        onDismiss?()
    }
}

/// Tells the controller when the SwiftUI content's ideal size changes, so the panel can follow it.
final class PanelHostingView: NSHostingView<MenuBarView> {
    var onIdealSizeChange: (() -> Void)?

    override func invalidateIntrinsicContentSize() {
        super.invalidateIntrinsicContentSize()
        onIdealSizeChange?()
    }
}
