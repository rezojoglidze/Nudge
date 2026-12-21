import FirebaseCore
@preconcurrency import FirebaseRemoteConfig
import Foundation
import NudgeCore
import os

/// Reads `RemoteSettings` from Firebase Remote Config, the only Firebase service Nudge uses.
///
/// Offline it keeps working: values come from the last successful fetch, which Firebase stores on disk,
/// or from the local defaults on a first launch without a network.
@MainActor
public final class FirebaseRemoteSettingsService: RemoteSettingsProviding {
    private enum Key {
        static let analyticsEnabled = "analytics_enabled"
    }

    private let remoteConfig: RemoteConfig
    private let logger = Logger.nudge("RemoteSettings")

    /// The Firebase configuration isn't in the public repository. Builds without it use the defaults.
    public static func fromMainBundle(minimumFetchInterval: TimeInterval) -> FirebaseRemoteSettingsService? {
        guard Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil else { return nil }
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
        return FirebaseRemoteSettingsService(minimumFetchInterval: minimumFetchInterval)
    }

    private init(minimumFetchInterval: TimeInterval) {
        remoteConfig = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        settings.minimumFetchInterval = minimumFetchInterval
        remoteConfig.configSettings = settings
        remoteConfig.setDefaults([
            Key.analyticsEnabled: NSNumber(value: RemoteSettings.defaults.isAnalyticsEnabled),
        ])
    }

    public var current: RemoteSettings {
        RemoteSettings(isAnalyticsEnabled: remoteConfig.configValue(forKey: Key.analyticsEnabled).boolValue)
    }

    public func start(onChange: @escaping @MainActor (RemoteSettings) -> Void) {
        remoteConfig.fetchAndActivate { [weak self] status, error in
            Task { @MainActor in
                guard let self else { return }
                if let error {
                    self.logger.info("Remote settings unchanged: \(error.localizedDescription, privacy: .public)")
                    return
                }
                guard status != .error else { return }
                onChange(self.current)
            }
        }
    }
}
