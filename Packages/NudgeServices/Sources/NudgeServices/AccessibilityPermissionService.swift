import AppKit
import ApplicationServices
import CoreGraphics
import NudgeCore

@MainActor
public final class AccessibilityPermissionService: AccessibilityPermissionProviding {
    private static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    public init() {}

    /// Inside a running app, `CGPreflightPostEventAccess` keeps returning its first answer, so it
    /// never notices the switch being turned on. `AXIsProcessTrusted` follows changes made in System
    /// Settings, and the same switch is what allows posting pointer events.
    public var isTrusted: Bool { AXIsProcessTrusted() }

    public func requestAccess() {
        _ = CGRequestPostEventAccess()
    }

    public func openSystemSettings() {
        guard let url = Self.settingsURL else { return }
        NSWorkspace.shared.open(url)
    }
}
