import AppKit
import CoreGraphics
import NudgeCore

@MainActor
public final class AccessibilityPermissionService: AccessibilityPermissionProviding {
    private static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")

    public init() {}

    public var isTrusted: Bool { CGPreflightPostEventAccess() }

    public func requestAccess() {
        _ = CGRequestPostEventAccess()
    }

    public func openSystemSettings() {
        guard let url = Self.settingsURL else { return }
        NSWorkspace.shared.open(url)
    }
}
