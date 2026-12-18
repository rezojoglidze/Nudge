public enum SystemEvent: Equatable, Sendable {
    case didWake
    case screenLocked
    case screenUnlocked
}

@MainActor
public protocol SystemEventMonitoring: AnyObject {
    func startMonitoring(_ handler: @escaping @MainActor (SystemEvent) -> Void)
    func stopMonitoring()
}

@MainActor
public protocol PowerSourceMonitoring: AnyObject {
    var currentStatus: PowerStatus { get }
    func startMonitoring(_ onChange: @escaping @MainActor (PowerStatus) -> Void)
    func stopMonitoring()
}
