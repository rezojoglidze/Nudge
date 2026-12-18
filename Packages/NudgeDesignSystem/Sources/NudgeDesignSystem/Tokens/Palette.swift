import AppKit
import SwiftUI

/// Orbit color tokens: deep plum and graphite surfaces, a warm peach accent, rose and lilac highlights.
/// Every color adapts to light and dark appearance, and to Increase Contrast where it carries meaning.
/// Text pairs meet WCAG AA against the surfaces they sit on (accent 10:1 dark, 6.8:1 light).
public enum Palette {
    // MARK: Surfaces

    /// The menu bar panel and Settings content background.
    public static let canvas = Color(light: 0xFFF9FC, dark: 0x251F2E)
    /// The panel's diagonal wash, from its top-leading corner.
    private static let canvasTop = Color(light: 0xFFF5F3, dark: 0x372841)
    private static let canvasMiddle = Color(light: 0xFFF7FA, dark: 0x241F30)
    private static let canvasBottom = Color(light: 0xFFF8FE, dark: 0x211C2C)
    private static let sidebarTop = Color(light: 0xF4E8F5, dark: 0x302439)
    private static let sidebarBottom = Color(light: 0xF4E8F5, dark: 0x281E35)
    /// Grouped rows in Settings.
    public static let card = Color(light: 0xFFFFFF, dark: 0x322A3C)
    /// Pressable fills: unselected mode pills, pair tiles, secondary buttons.
    public static let press = Color(light: 0x243653, lightAlpha: 0.05, dark: 0xFFFFFF, darkAlpha: 0.07)
    /// Hover over a pressable fill, and the selected sidebar destination.
    public static let nav = Color(light: 0x183E67, lightAlpha: 0.08, dark: 0xD9BAFF, darkAlpha: 0.13)
    /// Segmented control and field tracks.
    public static let rail = Color(light: 0xECDFED, dark: 0x000000, darkAlpha: 0.2)
    /// The selected segment.
    public static let selected = Color(light: 0xFFFFFF, dark: 0x5E486D)

    // MARK: Text

    public static let primaryText = Color(light: 0x2F2038, dark: 0xFFF8FF)
    /// Section titles and row labels that sit a step below primary text.
    public static let titleText = Color(light: 0x42284D, dark: 0xF8EDFA)
    public static let secondaryText = Color(
        light: 0x6B536F, dark: 0xC3B9CF,
        highContrastLight: 0x333341, highContrastDark: 0xECEEFA
    )

    // MARK: Accent

    public static let accent = Color(light: 0x923959, dark: 0xFFC097)
    /// Lilac, used for waiting states and the second keycap tone.
    public static let lilac = Color(light: 0x704190, dark: 0xC1A3FF)
    /// Switch tracks and slider fills.
    public static let track = Color(light: 0xA24165, dark: 0xFFA988)
    /// Text on the primary gradient and on accent fills.
    public static let onAccent = Color(light: 0x391727, dark: 0x321C2A)
    /// The switch knob when on: white in light mode, ink in dark mode.
    public static let switchKnob = Color(light: 0xFFFFFF, dark: 0x321C2A)
    public static let switchOff = Color(light: 0x737D8D, dark: 0x737D8D)
    /// A faint accent fill for callouts and selected tiles.
    public static let accentWash = Color(light: 0x993261, lightAlpha: 0.07, dark: 0xFFC2A2, darkAlpha: 0.09)
    public static let glow = Color(light: 0xD96A93, lightAlpha: 0.22, dark: 0xEFA1F1, darkAlpha: 0.23)

    // MARK: Status

    public static let calm = lilac
    public static let caution = Color(light: 0x8E4805, dark: 0xFFD096)
    public static let cautionWash = Color(light: 0xDC9641, lightAlpha: 0.1, dark: 0xDC9641, darkAlpha: 0.08)
    public static let critical = Color(light: 0xA7223A, dark: 0xFFB0AE)
    public static let neutral = secondaryText

    // MARK: Lines

    public static let line = Color(
        light: 0x182337, lightAlpha: 0.13, dark: 0xFFFFFF, darkAlpha: 0.11,
        highContrastLight: 0x111125, highContrastLightAlpha: 0.34,
        highContrastDark: 0xFFFFFF, highContrastDarkAlpha: 0.28
    )
    /// The panel's outline against whatever is behind it.
    public static let panelEdge = Color(
        light: 0x2F2038, lightAlpha: 0.14, dark: 0xFFFFFF, darkAlpha: 0.19,
        highContrastLight: 0x111125, highContrastLightAlpha: 0.5,
        highContrastDark: 0xFFFFFF, highContrastDarkAlpha: 0.5
    )
    public static let ringTrack = Color(light: 0x2F2038, lightAlpha: 0.1, dark: 0xFFFFFF, darkAlpha: 0.12)
    public static let shadow = Color(light: 0x2F2038, lightAlpha: 0.12, dark: 0x000000, darkAlpha: 0.35)

    // MARK: Orbit illustration

    /// The movement illustration is a deep plum night sky in both appearances.
    public enum Orbit {
        public static let base = Color(hex: 0x3C2E50)
        public static let middle = Color(hex: 0x472F52)
        public static let edge = Color(hex: 0x332748)
        public static let bloom = Color(hex: 0x9B58A3, alpha: 0.33)
        public static let title = Color(hex: 0xFFF2F5)
        public static let caption = Color(hex: 0xF0D6F7)
        public static let link = Color(hex: 0xFFD1B5)
        public static let trace = Color(hex: 0xFFC2A2)
        public static let control = Color(hex: 0xFFE0CE)
        public static let peachLine = Color(hex: 0xFFC79F)
        public static let lilacLine = Color(hex: 0xD4A4FF)
        public static let pointer = Color(hex: 0xFFFFFF)
        public static let pointerStroke = Color(hex: 0x162839)
        public static let pointerFacet = Color(hex: 0x94EADB)
        public static let hover = Color(hex: 0x21092A, alpha: 0.2)
    }

    /// A soft bloom behind the live countdown.
    public static let meterBloom = Color(hex: 0xD38AD7, alpha: 0.16)

    // MARK: Gradients

    /// Peach to rose with a lilac edge. Twice as wide as its button so hover can slide it.
    public static let action = LinearGradient(
        stops: [
            .init(color: Color(light: 0xFFC39A, dark: 0xFFBC90), location: 0),
            .init(color: Color(light: 0xFFB0BE, dark: 0xFFADC3), location: 0.56),
            .init(color: Color(light: 0xCEBAFF, dark: 0xC8ACFF), location: 1),
        ],
        startPoint: UnitPoint(x: 0, y: 0.38),
        endPoint: UnitPoint(x: 1, y: 0.62)
    )

    public static let canvasGradient = LinearGradient(
        stops: [
            .init(color: canvasTop, location: 0),
            .init(color: canvasMiddle, location: 0.47),
            .init(color: canvasBottom, location: 1),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let sidebarGradient = LinearGradient(colors: [sidebarTop, sidebarBottom], startPoint: .top, endPoint: .bottom)

    public static let orbitGradient = LinearGradient(
        stops: [
            .init(color: Orbit.base, location: 0),
            .init(color: Orbit.middle, location: 0.55),
            .init(color: Orbit.edge, location: 1),
        ],
        startPoint: UnitPoint(x: 0, y: 0.2),
        endPoint: UnitPoint(x: 1, y: 0.8)
    )
}

extension Color {
    init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(nsColor: NSColor(hex: hex, alpha: alpha))
    }

    /// High-contrast values default to the regular ones, so only colors that carry meaning need them.
    init(
        light: UInt32, lightAlpha: CGFloat = 1,
        dark: UInt32, darkAlpha: CGFloat = 1,
        highContrastLight: UInt32? = nil, highContrastLightAlpha: CGFloat? = nil,
        highContrastDark: UInt32? = nil, highContrastDarkAlpha: CGFloat? = nil
    ) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let match = appearance.bestMatch(from: [
                .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
            ])
            switch match {
            case .darkAqua:
                return NSColor(hex: dark, alpha: darkAlpha)
            case .accessibilityHighContrastDarkAqua:
                return NSColor(hex: highContrastDark ?? dark, alpha: highContrastDarkAlpha ?? darkAlpha)
            case .accessibilityHighContrastAqua:
                return NSColor(hex: highContrastLight ?? light, alpha: highContrastLightAlpha ?? lightAlpha)
            default:
                return NSColor(hex: light, alpha: lightAlpha)
            }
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
