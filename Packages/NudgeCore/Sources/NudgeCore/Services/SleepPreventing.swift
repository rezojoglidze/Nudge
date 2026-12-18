public struct SleepPreventionRequest: Equatable, Sendable {
    public var preventSystemSleep: Bool
    public var preventDisplaySleep: Bool

    public static let none = SleepPreventionRequest(preventSystemSleep: false, preventDisplaySleep: false)

    public init(preventSystemSleep: Bool, preventDisplaySleep: Bool) {
        self.preventSystemSleep = preventSystemSleep
        self.preventDisplaySleep = preventDisplaySleep
    }
}

public struct SleepPreventionError: Error, Equatable, Sendable {
    public let code: Int32

    public init(code: Int32) {
        self.code = code
    }
}

/// Holds power assertions. `apply` is idempotent: it creates or releases assertions to match the request.
@MainActor
public protocol SleepPreventing: AnyObject {
    func apply(_ request: SleepPreventionRequest) throws(SleepPreventionError)
    func releaseAll()
}
