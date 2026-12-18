import Foundation
import IOKit.ps
import NudgeCore

/// Observes the power source with IOKit notifications; no polling.
@MainActor
public final class PowerSourceMonitor: PowerSourceMonitoring {
    public private(set) var currentStatus: PowerStatus
    private var runLoopSource: CFRunLoopSource?
    private var onChange: (@MainActor (PowerStatus) -> Void)?

    public init() {
        currentStatus = Self.readStatus()
    }

    public func startMonitoring(_ onChange: @escaping @MainActor (PowerStatus) -> Void) {
        self.onChange = onChange
        currentStatus = Self.readStatus()
        guard runLoopSource == nil else { return }
        let context = Unmanaged.passUnretained(self).toOpaque()
        let callback: IOPowerSourceCallbackType = { context in
            guard let context else { return }
            let monitor = Unmanaged<PowerSourceMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.powerSourcesDidChange() }
        }
        guard let source = IOPSNotificationCreateRunLoopSource(callback, context)?.takeRetainedValue() else { return }
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        runLoopSource = source
    }

    public func stopMonitoring() {
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        runLoopSource = nil
        onChange = nil
    }

    private func powerSourcesDidChange() {
        let status = Self.readStatus()
        guard status != currentStatus else { return }
        currentStatus = status
        onChange?(status)
    }

    private static func readStatus() -> PowerStatus {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return .externalPower }
        let providingSource = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] ?? []
        let descriptions = sources.compactMap {
            IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any]
        }
        return PowerStatusParser.status(providingSource: providingSource, descriptions: descriptions)
    }
}

enum PowerStatusParser {
    static func status(providingSource: String?, descriptions: [[String: Any]]) -> PowerStatus {
        let battery = descriptions.first { ($0[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType }
        let level = battery.flatMap { description -> Int? in
            guard let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let maximum = description[kIOPSMaxCapacityKey] as? Int,
                  maximum > 0
            else { return nil }
            return Int((Double(current) / Double(maximum) * 100).rounded())
        }
        return PowerStatus(
            hasBattery: battery != nil,
            isOnBatteryPower: providingSource == kIOPSBatteryPowerValue,
            batteryLevel: level
        )
    }
}
