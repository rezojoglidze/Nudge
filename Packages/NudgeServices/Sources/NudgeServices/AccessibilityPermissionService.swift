import AppKit
import ApplicationServices
import CoreGraphics
import NudgeCore

@MainActor
public final class AccessibilityPermissionService: AccessibilityPermissionProviding {
    private static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    public init() {}

    /// Posting pointer events needs the PostEvent privilege, which the App Sandbox allows and System Settings
    /// lists under Accessibility. Inside a running app `CGPreflightPostEventAccess` keeps returning its first
    /// answer, so `AXIsProcessTrusted`, which follows changes made in System Settings, also counts wherever it
    /// reports the switch being turned on while Nudge runs.
    public var isTrusted: Bool { CGPreflightPostEventAccess() || AXIsProcessTrusted() }

    public func requestAccess() {
        _ = CGRequestPostEventAccess()
    }

    public func openSystemSettings() {
        guard let url = Self.settingsURL else { return }
        NSWorkspace.shared.open(url)
    }
}
