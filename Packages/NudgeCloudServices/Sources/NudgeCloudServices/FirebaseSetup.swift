import FirebaseCore
import Foundation

/// Both Firebase services share one app. The configuration isn't in the public repository, so builds
/// without it use neither.
@MainActor
enum FirebaseSetup {
    /// Kept here rather than asked of Firebase: `FirebaseApp.app()` and `allApps` log an error whenever no
    /// app exists yet, which is exactly when this is checked.
    private static var isConfigured = false

    static var isAvailable: Bool {
        Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
    }

    /// Analytics doesn't collect at this point: the Info.plist turns collection off until it's allowed.
    static func configureIfNeeded() {
        guard !isConfigured else { return }
        FirebaseApp.configure()
        isConfigured = true
    }
}
