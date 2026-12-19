import AppKit
import NudgeCore
import NudgeDesignSystem
import Observation
import SwiftUI

/// Turns a key press into a recording decision. Pure, so it can be tested without events.
enum ShortcutCapture {
    enum Outcome: Equatable {
        case cancel
        case clear
        case record(GlobalShortcut)
        case needsModifier
    }

    static let escapeKeyCode: UInt16 = 53
    static let deleteKeyCodes: Set<UInt16> = [51, 117]

    static func interpret(keyCode: UInt16, modifiers: ShortcutModifiers, characters: String?) -> Outcome {
        if modifiers.isEmpty, keyCode == escapeKeyCode { return .cancel }
        if modifiers.isEmpty, deleteKeyCodes.contains(keyCode) { return .clear }
        let printable = characters?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let label = GlobalShortcut.specialKeyLabel(for: UInt32(keyCode)) ?? printable.flatMap { $0.isEmpty ? nil : $0 } ?? "?"
        guard let shortcut = try? GlobalShortcut(keyCode: UInt32(keyCode), modifiers: modifiers, keyLabel: label) else {
            return .needsModifier
        }
        return .record(shortcut)
    }

    static func modifiers(from flags: NSEvent.ModifierFlags) -> ShortcutModifiers {
        var modifiers: ShortcutModifiers = []
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.command) { modifiers.insert(.command) }
        return modifiers
    }
}

/// Listens for one key press inside Settings while recording. Events never leave the app.
@MainActor
@Observable
final class ShortcutRecorderModel {
    enum Hint {
        case couldNotStart
        case needsModifier

        var message: String {
            switch self {
            case .couldNotStart: .localized("Couldn’t start recording. Try again.")
            case .needsModifier: .localized("Include Command, Option or Control, or use a function key on its own.")
            }
        }
    }

    private(set) var hint: Hint?
    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private weak var target: SettingsViewModel?

    func start(for viewModel: SettingsViewModel) {
        guard monitor == nil else { return }
        viewModel.shortcutRecordingDidChange(isRecording: true)
        guard viewModel.isRecordingShortcut else { return }
        target = viewModel
        hint = nil
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            let outcome = ShortcutCapture.interpret(
                keyCode: event.keyCode,
                modifiers: ShortcutCapture.modifiers(from: event.modifierFlags),
                characters: event.charactersIgnoringModifiers
            )
            let captured = MainActor.assumeIsolated { self.handle(outcome) }
            return captured ? nil : event
        }
        if monitor == nil {
            stop()
            hint = .couldNotStart
        }
    }

    private func handle(_ outcome: ShortcutCapture.Outcome) -> Bool {
        guard let target else { return false }
        switch outcome {
        case .needsModifier:
            hint = .needsModifier
            return true
        case .cancel: break
        case .clear: target.setShortcut(nil)
        case .record(let shortcut): target.setShortcut(shortcut)
        }
        stop()
        return true
    }

    /// A disappearing view may never get another SwiftUI change notification.
    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        hint = nil
        target?.shortcutRecordingDidChange(isRecording: false)
        target = nil
    }
}

/// Record, change or clear the global shortcut. Clear appears only when there's one to clear.
struct ShortcutRecorderControls: View {
    let viewModel: SettingsViewModel
    let model: ShortcutRecorderModel

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            if viewModel.isRecordingShortcut {
                Button(String.localized("Cancel"), action: model.stop)
                    .buttonStyle(MicroButtonStyle())
            } else {
                Button(viewModel.shortcut == nil ? String.localized("Record Shortcut…") : String.localized("Change…")) {
                    model.start(for: viewModel)
                }
                .buttonStyle(MicroButtonStyle())
                .accessibilityLabel(viewModel.shortcut == nil ? String.localized("Record shortcut") : String.localized("Change shortcut"))
                if viewModel.shortcut != nil {
                    Button(String.localized("Clear")) { viewModel.setShortcut(nil) }
                        .buttonStyle(TextActionButtonStyle())
                        .accessibilityLabel(String.localized("Clear shortcut"))
                }
            }
        }
    }
}
