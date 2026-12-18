@MainActor
public protocol SessionNotifying: AnyObject {
    func requestAuthorizationIfNeeded() async
    func notifySessionCompleted(_ summary: SessionSummary) async
}

@MainActor
public protocol PreferencesStoring: AnyObject {
    func load() -> NudgePreferences
    func save(_ preferences: NudgePreferences)
}

public enum LaunchAtLoginStatus: Equatable, Sendable {
    case enabled
    case disabled
    /// Registered, but the user must allow it in System Settings → General → Login Items.
    case requiresApproval
}

@MainActor
public protocol LaunchAtLoginControlling: AnyObject {
    var status: LaunchAtLoginStatus { get }
    func setEnabled(_ enabled: Bool) throws
    func openSystemSettings()
}

public enum ShortcutRegistrationError: Error, Equatable, Sendable {
    /// Another app already owns this key combination.
    case alreadyInUse
    case failed(status: Int32)
}

@MainActor
public protocol GlobalShortcutRegistering: AnyObject {
    /// The shortcut currently registered with the system, if any.
    var activeShortcut: GlobalShortcut? { get }
    var onTrigger: (@MainActor () -> Void)? { get set }
    /// Replaces the registered shortcut. Passing `nil` unregisters it.
    func register(_ shortcut: GlobalShortcut?) throws(ShortcutRegistrationError)
}
