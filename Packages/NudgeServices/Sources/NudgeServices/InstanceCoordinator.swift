import AppKit
import Foundation

/// Keeps Nudge to one running copy. Opening Nudge again normally reaches the running copy through
/// LaunchServices; a second copy (another build, or `open -n`) asks the first one to show its panel and
/// then quits, so there is never a second menu bar icon, global shortcut or set of timers.
///
/// The request is a local distributed notification carrying no data, which needs no permission.
@MainActor
public final class InstanceCoordinator {
    public struct Instance: Equatable, Sendable {
        public let processIdentifier: pid_t
        public let launchDate: Date?

        public init(processIdentifier: pid_t, launchDate: Date?) {
            self.processIdentifier = processIdentifier
            self.launchDate = launchDate
        }

        /// Launch order, with the process identifier breaking ties when two copies start together.
        func launched(before other: Instance) -> Bool {
            if let launchDate, let otherDate = other.launchDate, launchDate != otherDate {
                return launchDate < otherDate
            }
            return processIdentifier < other.processIdentifier
        }
    }

    private let bundleIdentifier: String
    private let current: Instance
    private var observer: (any NSObjectProtocol)?

    public init(bundleIdentifier: String) {
        self.bundleIdentifier = bundleIdentifier
        let process = NSRunningApplication.current
        current = Instance(processIdentifier: process.processIdentifier, launchDate: process.launchDate)
    }

    private var panelRequest: Notification.Name { Notification.Name("\(bundleIdentifier).showPanel") }

    /// A copy that was already running when this one launched, if any.
    public func runningCopy() -> Instance? {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
            .filter { !$0.isTerminated }
            .map { Instance(processIdentifier: $0.processIdentifier, launchDate: $0.launchDate) }
        return Self.earlierInstance(among: running, than: current)
    }

    /// Lets the copy that keeps running take over activation, then asks it to show its panel. Without
    /// the hand-off, this copy's own activation would take focus from that panel and close it.
    public func requestPanelFromRunningCopy() {
        if let copy = runningCopy(), let application = NSRunningApplication(processIdentifier: copy.processIdentifier) {
            NSApplication.shared.yieldActivation(to: application)
        }
        DistributedNotificationCenter.default().postNotificationName(panelRequest, object: nil, userInfo: nil, deliverImmediately: true)
    }

    /// Shows the panel when a later copy asks. Replaces any earlier handler.
    public func handlePanelRequests(_ handler: @escaping @MainActor () -> Void) {
        stopHandlingPanelRequests()
        observer = DistributedNotificationCenter.default().addObserver(forName: panelRequest, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated(handler)
        }
    }

    public func stopHandlingPanelRequests() {
        if let observer {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
        observer = nil
    }

    nonisolated static func earlierInstance(among instances: [Instance], than current: Instance) -> Instance? {
        instances
            .filter { $0.processIdentifier != current.processIdentifier && $0.launched(before: current) }
            .min { $0.launched(before: $1) }
    }
}
