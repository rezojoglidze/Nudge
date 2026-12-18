import AppKit
import NudgeCore

/// Wake, lock, and user-switch notifications. Fast user switching is treated like locking.
@MainActor
public final class WorkspaceEventMonitor: SystemEventMonitoring {
    private static let screenLocked = Notification.Name("com.apple.screenIsLocked")
    private static let screenUnlocked = Notification.Name("com.apple.screenIsUnlocked")

    private var observers: [(center: NotificationCenter, token: any NSObjectProtocol)] = []

    public init() {}

    public func startMonitoring(_ handler: @escaping @MainActor (SystemEvent) -> Void) {
        stopMonitoring()
        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()
        observe(NSWorkspace.didWakeNotification, on: workspace, as: .didWake, handler)
        observe(NSWorkspace.sessionDidResignActiveNotification, on: workspace, as: .screenLocked, handler)
        observe(NSWorkspace.sessionDidBecomeActiveNotification, on: workspace, as: .screenUnlocked, handler)
        observe(Self.screenLocked, on: distributed, as: .screenLocked, handler)
        observe(Self.screenUnlocked, on: distributed, as: .screenUnlocked, handler)
    }

    public func stopMonitoring() {
        for observer in observers {
            observer.center.removeObserver(observer.token)
        }
        observers.removeAll()
    }

    private func observe(
        _ name: Notification.Name,
        on center: NotificationCenter,
        as event: SystemEvent,
        _ handler: @escaping @MainActor (SystemEvent) -> Void
    ) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { handler(event) }
        }
        observers.append((center, token))
    }
}
