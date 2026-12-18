import Carbon.HIToolbox
import NudgeCore
import Observation

private let hotKeySignature: OSType = 0x4E44_4745

/// Registers the global shortcut with `RegisterEventHotKey`, which needs no special permission and
/// receives only this one key combination: nothing else typed is ever seen.
@MainActor
@Observable
public final class CarbonShortcutService: GlobalShortcutRegistering {
    public private(set) var activeShortcut: GlobalShortcut?
    @ObservationIgnored public var onTrigger: (@MainActor () -> Void)?
    @ObservationIgnored private var hotKeyReference: EventHotKeyRef?
    @ObservationIgnored private var handlerReference: EventHandlerRef?

    public init() {}

    public func register(_ shortcut: GlobalShortcut?) throws(ShortcutRegistrationError) {
        unregisterHotKey()
        guard let shortcut else { return }
        try installHandlerIfNeeded()
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(
            shortcut.keyCode,
            CarbonModifiers.flags(for: shortcut.modifiers),
            EventHotKeyID(signature: hotKeySignature, id: 1),
            GetEventDispatcherTarget(),
            0,
            &reference
        )
        guard status == noErr, let reference else {
            throw status == OSStatus(eventHotKeyExistsErr) ? .alreadyInUse : .failed(status: status)
        }
        hotKeyReference = reference
        activeShortcut = shortcut
    }

    private func unregisterHotKey() {
        if let hotKeyReference {
            UnregisterEventHotKey(hotKeyReference)
        }
        hotKeyReference = nil
        activeShortcut = nil
    }

    private func installHandlerIfNeeded() throws(ShortcutRegistrationError) {
        guard handlerReference == nil else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(GetEventDispatcherTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr, hotKeyID.signature == hotKeySignature else { return OSStatus(eventNotHandledErr) }
            let service = Unmanaged<CarbonShortcutService>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { service.onTrigger?() }
            return noErr
        }, 1, &eventType, context, &handlerReference)
        guard status == noErr else { throw .failed(status: status) }
    }
}

enum CarbonModifiers {
    static func flags(for modifiers: ShortcutModifiers) -> UInt32 {
        var flags = 0
        if modifiers.contains(.command) { flags |= cmdKey }
        if modifiers.contains(.option) { flags |= optionKey }
        if modifiers.contains(.control) { flags |= controlKey }
        if modifiers.contains(.shift) { flags |= shiftKey }
        return UInt32(flags)
    }
}
