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
    private(set) var isRecording = false
    private(set) var hint: String?
    @ObservationIgnored private var monitor: Any?

    func start(onCapture: @escaping @MainActor (GlobalShortcut?) -> Void) {
        stop()
        isRecording = true
        hint = nil
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated {
                self?.handle(event, onCapture: onCapture)
            }
            return nil
        }
    }

    func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        isRecording = false
    }

    private func handle(_ event: NSEvent, onCapture: @MainActor (GlobalShortcut?) -> Void) {
        let outcome = ShortcutCapture.interpret(
            keyCode: event.keyCode,
            modifiers: ShortcutCapture.modifiers(from: event.modifierFlags),
            characters: event.charactersIgnoringModifiers
        )
        switch outcome {
        case .cancel:
            stop()
        case .clear:
            stop()
            onCapture(nil)
        case .record(let shortcut):
            stop()
            onCapture(shortcut)
        case .needsModifier:
            hint = "Include ⌘, ⌥, or ⌃"
        }
    }
}

struct ShortcutRecorder: View {
    let shortcut: GlobalShortcut?
    let onChange: @MainActor (GlobalShortcut?) -> Void
    let onRecordingChange: @MainActor (Bool) -> Void
    @State private var model = ShortcutRecorderModel()

    private static let fieldWidth: CGFloat = 140

    var body: some View {
        HStack(spacing: Spacing.small) {
            if let hint = model.hint, model.isRecording {
                Text(hint)
                    .font(Typography.caption)
                    .foregroundStyle(Palette.caution)
            }
            Button {
                model.isRecording ? model.stop() : model.start(onCapture: onChange)
            } label: {
                Text(model.isRecording ? "Type shortcut…" : shortcut?.displayString ?? "Record Shortcut")
                    .font(model.isRecording || shortcut == nil ? Typography.body : Typography.keycap)
                    .foregroundStyle(model.isRecording ? Palette.accent : .primary)
                    .frame(width: Self.fieldWidth)
            }
            .accessibilityLabel(model.isRecording ? "Recording shortcut" : "Shortcut")
            .accessibilityValue(shortcut?.displayString ?? "None")
            .accessibilityHint("Press to record a new shortcut")
            if shortcut != nil, !model.isRecording {
                Button {
                    onChange(nil)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Remove shortcut")
                .accessibilityLabel("Remove shortcut")
            }
        }
        .onChange(of: model.isRecording) { _, isRecording in
            onRecordingChange(isRecording)
        }
        .onDisappear { model.stop() }
    }
}
