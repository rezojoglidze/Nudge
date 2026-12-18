import AppKit
import SwiftUI

/// Color tokens. Every color adapts to light and dark appearance.
/// The accent meets WCAG AA (4.5:1) against white in light mode and against the dark popover in dark mode.
public enum Palette {
    public static let accent = Color(light: 0x0D8572, dark: 0x3DD9BD)
    public static let onAccent = Color(light: 0xFFFFFF, dark: 0x0B1F1B)
    /// A faint accent fill behind icons and selected tiles.
    public static let accentWash = Color(light: 0x0D8572, lightAlpha: 0.12, dark: 0x3DD9BD, darkAlpha: 0.14)
    /// A barely-there accent glow for large backgrounds.
    public static let accentGlow = Color(light: 0x0D8572, lightAlpha: 0.08, dark: 0x3DD9BD, darkAlpha: 0.08)
    public static let calm = Color(light: 0x4F63D8, dark: 0x93A0FF)
    public static let caution = Color(light: 0xB86200, dark: 0xFFB547)
    public static let critical = Color(nsColor: .systemRed)
    public static let neutral = Color(nsColor: .secondaryLabelColor)

    public static let surface = Color(light: 0x000000, lightAlpha: 0.045, dark: 0xFFFFFF, darkAlpha: 0.06)
    public static let surfaceStroke = Color(light: 0x000000, lightAlpha: 0.07, dark: 0xFFFFFF, darkAlpha: 0.08)
    public static let surfaceStrokeHighContrast = Color(light: 0x000000, lightAlpha: 0.3, dark: 0xFFFFFF, darkAlpha: 0.35)
    public static let ringTrack = Color(light: 0x000000, lightAlpha: 0.08, dark: 0xFFFFFF, darkAlpha: 0.1)
    public static let segmentTrack = Color(light: 0x000000, lightAlpha: 0.055, dark: 0xFFFFFF, darkAlpha: 0.07)
    public static let segmentThumb = Color(light: 0xFFFFFF, lightAlpha: 1, dark: 0xFFFFFF, darkAlpha: 0.2)
    public static let hoverFill = Color(light: 0x000000, lightAlpha: 0.06, dark: 0xFFFFFF, darkAlpha: 0.08)
    public static let pressedFill = Color(light: 0x000000, lightAlpha: 0.1, dark: 0xFFFFFF, darkAlpha: 0.13)
    public static let shadow = Color(light: 0x000000, lightAlpha: 0.12, dark: 0x000000, darkAlpha: 0.35)
}

extension Color {
    init(light: UInt32, lightAlpha: CGFloat = 1, dark: UInt32, darkAlpha: CGFloat = 1) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light, alpha: isDark ? darkAlpha : lightAlpha)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
