import Foundation
import NudgeCore
import UserNotifications

/// Posts the session-complete notification. Requires an app bundle, so it is never used in tests.
@MainActor
public final class UserNotificationService: NSObject, SessionNotifying, UNUserNotificationCenterDelegate {
    private static let completionIdentifier = "session-completed"
    private let center: UNUserNotificationCenter

    override public init() {
        center = .current()
        super.init()
        center.delegate = self
    }

    public func requestAuthorizationIfNeeded() async {
        let status = await center.notificationSettings().authorizationStatus
        guard status == .notDetermined else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    public func notifySessionCompleted(_ summary: SessionSummary) async {
        let content = UNMutableNotificationContent()
        content.title = .localized("Session complete")
        content.body = SessionSummaryFormatter.notificationBody(for: summary)
        content.sound = .default
        let request = UNNotificationRequest(identifier: Self.completionIdentifier, content: content, trigger: nil)
        try? await center.add(request)
    }

    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

enum SessionSummaryFormatter {
    static func notificationBody(for summary: SessionSummary) -> String {
        let duration = summary.activeDuration.formatted(
            .units(allowed: [.hours, .minutes], width: .wide, maximumUnitCount: 2).locale(Localization.locale)
        )
        switch summary.mode {
        case .keepAwake:
            return .localized("Your Mac stayed awake for \(duration).")
        case .moveCursor, .both:
            let nudges = String.localized("\(summary.movementCount) nudges")
            return .localized("Nudge kept your Mac active for \(duration) with \(nudges).")
        }
    }
}
