import NudgeCore
import Observation

/// The first-launch flow. Checks Accessibility access once a second, but only while the permission
/// step is on screen and access hasn't been granted yet.
@MainActor
@Observable
public final class OnboardingViewModel {
    public enum Step: Int, CaseIterable, Comparable, Sendable {
        case welcome
        case permission
        case ready

        public static func < (lhs: Step, rhs: Step) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    static let pollInterval: Duration = .seconds(1)

    public private(set) var step: Step = .welcome
    public private(set) var isPermissionGranted: Bool
    /// Called once when access is granted, so the window can come back to the front.
    @ObservationIgnored public var onPermissionGranted: (@MainActor () -> Void)?

    private let permissions: any AccessibilityPermissionProviding
    private let shortcuts: any GlobalShortcutRegistering
    private let clock: any SessionClock
    private let iconStyle: @MainActor () -> MenuBarIconStyle
    private let onFinish: @MainActor () -> Void
    private let usage: (any UsageRecording)?
    @ObservationIgnored private var reportedScreen: AnalyticsScreen?
    @ObservationIgnored private var isVisible = false
    @ObservationIgnored private var pollTask: Task<Void, Never>?

    public init(
        permissions: any AccessibilityPermissionProviding,
        shortcuts: any GlobalShortcutRegistering,
        clock: any SessionClock,
        iconStyle: @escaping @MainActor () -> MenuBarIconStyle = { AppearancePreferences.default.menuBarIcon },
        usage: (any UsageRecording)? = nil,
        onFinish: @escaping @MainActor () -> Void
    ) {
        self.permissions = permissions
        self.shortcuts = shortcuts
        self.clock = clock
        self.iconStyle = iconStyle
        self.onFinish = onFinish
        self.usage = usage
        isPermissionGranted = permissions.isTrusted
    }

    var menuBarIcon: MenuBarIconStyle { iconStyle() }
    public var shortcutText: String? { shortcuts.activeShortcut?.displayString }
    public var isPolling: Bool { pollTask != nil }
    public var canGoBack: Bool { step != .welcome }

    public func advance() {
        guard let next = Step(rawValue: step.rawValue + 1) else {
            finish()
            return
        }
        step = next
        updatePolling()
        recordScreen()
    }

    public func goBack() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
        updatePolling()
        recordScreen()
    }

    public func requestAccess() {
        permissions.requestAccess()
        permissions.openSystemSettings()
    }

    public func finish() {
        setVisible(false)
        onFinish()
    }

    public func setVisible(_ visible: Bool) {
        isVisible = visible
        if visible { checkPermission() }
        updatePolling()
        if visible {
            recordScreen()
        } else {
            reportedScreen = nil
        }
    }

    /// Reports the visible step, once per change.
    private func recordScreen() {
        let screen: AnalyticsScreen = switch step {
        case .welcome: .onboardingWelcome
        case .permission: .onboardingPermission
        case .ready: .onboardingReady
        }
        guard isVisible, screen != reportedScreen else { return }
        reportedScreen = screen
        usage?.screenViewed(screen)
    }

    private func updatePolling() {
        let shouldPoll = isVisible && step == .permission && !isPermissionGranted
        guard shouldPoll != (pollTask != nil) else { return }
        guard shouldPoll else {
            pollTask?.cancel()
            pollTask = nil
            return
        }
        let clock = clock
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await clock.sleep(until: clock.now + Self.pollInterval)
                } catch {
                    return
                }
                self?.checkPermission()
            }
        }
    }

    private func checkPermission() {
        guard !isPermissionGranted, permissions.isTrusted else { return }
        isPermissionGranted = true
        updatePolling()
        onPermissionGranted?()
    }
}
