import IOKit.pwr_mgt
import NudgeCore

/// Prevents idle sleep with IOKit power assertions. Assertions are also released by the kernel
/// if the process exits unexpectedly.
@MainActor
public final class PowerAssertionService: SleepPreventing {
    private static let reason = "Nudge is keeping your Mac awake"

    private var systemAssertion: IOPMAssertionID?
    private var displayAssertion: IOPMAssertionID?

    public init() {}

    public func apply(_ request: SleepPreventionRequest) throws(SleepPreventionError) {
        try update(&systemAssertion, enabled: request.preventSystemSleep, type: kIOPMAssertionTypePreventUserIdleSystemSleep)
        try update(&displayAssertion, enabled: request.preventDisplaySleep, type: kIOPMAssertionTypePreventUserIdleDisplaySleep)
    }

    public func releaseAll() {
        release(&systemAssertion)
        release(&displayAssertion)
    }

    private func update(_ assertion: inout IOPMAssertionID?, enabled: Bool, type: String) throws(SleepPreventionError) {
        guard enabled != (assertion != nil) else { return }
        guard enabled else {
            release(&assertion)
            return
        }
        var identifier = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            type as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            Self.reason as CFString,
            &identifier
        )
        guard result == kIOReturnSuccess else { throw SleepPreventionError(code: result) }
        assertion = identifier
    }

    private func release(_ assertion: inout IOPMAssertionID?) {
        if let identifier = assertion {
            IOPMAssertionRelease(identifier)
        }
        assertion = nil
    }
}
