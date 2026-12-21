import FirebaseCore
import Foundation

/// Both Firebase services share one app. The configuration isn't in the public repository, so builds
/// without it use neither.
enum FirebaseSetup {
    static var isAvailable: Bool {
        Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
    }

    /// Analytics doesn't collect at this point: the Info.plist turns collection off until it's allowed.
    @MainActor
    static func configureIfNeeded() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }
}
