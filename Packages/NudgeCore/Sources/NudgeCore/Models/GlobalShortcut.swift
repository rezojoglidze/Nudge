/// Modifier keys of a global shortcut, independent of AppKit and Carbon.
public struct ShortcutModifiers: OptionSet, Hashable, Sendable, Codable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let control = ShortcutModifiers(rawValue: 1 << 0)
    public static let option = ShortcutModifiers(rawValue: 1 << 1)
    public static let shift = ShortcutModifiers(rawValue: 1 << 2)
    public static let command = ShortcutModifiers(rawValue: 1 << 3)

    /// Symbols in the order macOS displays them: ⌃⌥⇧⌘.
    public var symbols: String {
        [(Self.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
            .filter { contains($0.0) }
            .map(\.1)
            .joined()
    }
}

public enum ShortcutValidationError: Error, Equatable, Sendable {
    /// Global shortcuts need ⌘, ⌥ or ⌃ (function keys excepted) so they don't swallow normal typing.
    case missingModifier
}

/// A system-wide keyboard shortcut. `keyCode` is a hardware virtual key code;
/// `keyLabel` is captured when recording so it matches the user's keyboard layout.
public struct GlobalShortcut: Hashable, Sendable, Codable {
    public let keyCode: UInt32
    public let modifiers: ShortcutModifiers
    public let keyLabel: String

    public static let `default` = GlobalShortcut(uncheckedKeyCode: 45, modifiers: [.control, .option, .command], keyLabel: "N")

    public init(keyCode: UInt32, modifiers: ShortcutModifiers, keyLabel: String) throws(ShortcutValidationError) {
        let requiredModifiers: ShortcutModifiers = [.control, .option, .command]
        guard !modifiers.isDisjoint(with: requiredModifiers) || Self.isFunctionKey(keyCode) else {
            throw .missingModifier
        }
        self.init(uncheckedKeyCode: keyCode, modifiers: modifiers, keyLabel: keyLabel)
    }

    private init(uncheckedKeyCode: UInt32, modifiers: ShortcutModifiers, keyLabel: String) {
        keyCode = uncheckedKeyCode
        self.modifiers = modifiers
        self.keyLabel = keyLabel
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            keyCode: container.decode(UInt32.self, forKey: .keyCode),
            modifiers: container.decode(ShortcutModifiers.self, forKey: .modifiers),
            keyLabel: container.decode(String.self, forKey: .keyLabel)
        )
    }

    public var displayString: String { modifiers.symbols + keyLabel }

    public static func isFunctionKey(_ keyCode: UInt32) -> Bool {
        functionKeyNumbers[keyCode] != nil
    }

    /// A readable label for keys that don't produce a printable character.
    public static func specialKeyLabel(for keyCode: UInt32) -> String? {
        if let number = functionKeyNumbers[keyCode] { return "F\(number)" }
        return specialKeyLabels[keyCode]
    }

    private static let functionKeyNumbers: [UInt32: Int] = [
        122: 1, 120: 2, 99: 3, 118: 4, 96: 5, 97: 6, 98: 7, 100: 8, 101: 9, 109: 10,
        103: 11, 111: 12, 105: 13, 107: 14, 113: 15, 106: 16, 64: 17, 79: 18, 80: 19, 90: 20,
    ]

    private static let specialKeyLabels: [UInt32: String] = [
        36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "⎋", 117: "⌦",
        115: "↖", 119: "↘", 116: "⇞", 121: "⇟", 123: "←", 124: "→", 125: "↓", 126: "↑",
    ]
}
