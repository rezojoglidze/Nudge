@preconcurrency import FirebaseRemoteConfig
import Foundation
import NudgeCore
import os

/// Reads `RemoteSettings` from Firebase Remote Config. It doesn't depend on Analytics and works whether
/// or not usage statistics are on.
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

    /// Builds without the Firebase configuration use the defaults.
    public static func fromMainBundle(minimumFetchInterval: TimeInterval) -> FirebaseRemoteSettingsService? {
        guard FirebaseSetup.isAvailable else { return nil }
        FirebaseSetup.configureIfNeeded()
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
