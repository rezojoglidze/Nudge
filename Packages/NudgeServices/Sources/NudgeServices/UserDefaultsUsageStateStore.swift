import Foundation
import NudgeCore
import os

/// Keeps what usage reporting remembers between launches, apart from preferences so that opting out can
/// clear it without touching anything the person chose.
@MainActor
public final class UserDefaultsUsageStateStore: UsageStateStoring {
    public static let defaultKey = "usageReport.v1"

    private let defaults: UserDefaults
    private let key: String
    private let logger = Logger.nudge("Usage")

    public init(defaults: UserDefaults = .standard, key: String = defaultKey) {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> UsageReportState {
        guard let data = defaults.data(forKey: key) else { return .initial }
        do {
            return try JSONDecoder().decode(UsageReportState.self, from: data)
        } catch {
            logger.error("Discarding unreadable usage state: \(error.localizedDescription, privacy: .public)")
            return .initial
        }
    }

    public func save(_ state: UsageReportState) {
        do {
            defaults.set(try JSONEncoder().encode(state), forKey: key)
        } catch {
            logger.error("Failed to save usage state: \(error.localizedDescription, privacy: .public)")
        }
    }
}
