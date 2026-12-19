import CoreGraphics

/// A 4-point rhythm: 4, 8, 12, 16, 20, 24, 32, with 2 for optical nudges.
public enum Spacing {
    public static let xxSmall: CGFloat = 2
    public static let xSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 16
    public static let xLarge: CGFloat = 20
    public static let xxLarge: CGFloat = 24
    public static let xxxLarge: CGFloat = 32
}

public enum Radius {
    /// Keycaps.
    public static let xSmall: CGFloat = 5
    /// Tool buttons, sidebar items, small buttons, segment thumbs.
    public static let small: CGFloat = 8
    /// Mode pills and segment tracks.
    public static let medium: CGFloat = 10
    /// Pair tiles, grouped rows, callouts, the primary action.
    public static let large: CGFloat = 12
    /// The orbit illustration and the live meter.
    public static let xLarge: CGFloat = 16
    /// The menu bar panel itself.
    public static let panel: CGFloat = 24
}

/// Fixed component dimensions.
public enum Metrics {
    // MARK: Panel

    public static let popoverWidth: CGFloat = 358
    public static let panelInset: CGFloat = 18
    /// The panel never grows past the screen; leave room for the menu bar and the Dock.
    public static let panelScreenMargin: CGFloat = 64
    /// Space between the menu bar and the panel, and between the panel and the screen's side edges.
    public static let panelGap: CGFloat = 6
    public static let rowHeight: CGFloat = 40
    public static let compactRowHeight: CGFloat = 35
    public static let headerIconSize: CGFloat = 42
    public static let menuBarGlyphSize: CGFloat = 18

    /// The Orbit tile occupies 832 of the master’s 1024 units. Reserve just the visible
    /// tile beside the brand name, leaving the transparent canvas and shadow free to draw.
    public static func brandArtworkSide(for canvas: CGFloat) -> CGFloat {
        (canvas * 832 / 1024).rounded()
    }

    public static let toolButtonSize: CGFloat = 30
    public static let modeHeight: CGFloat = 34
    public static let orbitHeight: CGFloat = 130
    public static let orbitHeightLarge: CGFloat = 124
    /// The share of the illustration given to the path, on its trailing side.
    public static let orbitTraceShare: CGFloat = 0.54
    public static let orbitLinesShare: CGFloat = 0.68
    public static let pairHeight: CGFloat = 62
    public static let primaryButtonHeight: CGFloat = 41
    /// How far an action's label may shrink to stay on one line when a translation runs long.
    public static let actionLabelMinimumScale: CGFloat = 0.8
    /// Stop keeps a fixed share of the action row, so Pause and Resume never move it.
    public static let secondaryActionShare: CGFloat = 0.38
    public static let dialDiameter: CGFloat = 97
    public static let dialLineWidth: CGFloat = 5
    public static let dialDotSize: CGFloat = 7
    public static let meterHeight: CGFloat = 190

    // MARK: Controls

    public static let patternHeight: CGFloat = 43
    public static let patternSymbolHeight: CGFloat = 17
    public static let segmentHeight: CGFloat = 27
    public static let segmentPadding: CGFloat = 3
    public static let switchWidth: CGFloat = 36
    public static let switchHeight: CGFloat = 20
    public static let switchKnob: CGFloat = 16
    public static let intervalFieldWidth: CGFloat = 62
    public static let distanceSliderWidth: CGFloat = 150
    public static let compactSliderWidth: CGFloat = 120
    public static let valueLabelWidth: CGFloat = 44
    public static let rowIconWidth: CGFloat = 18
    public static let statusDotSize: CGFloat = 7
    public static let hairline: CGFloat = 1
    public static let keycapHeight: CGFloat = 22
    public static let keycapMinWidth: CGFloat = 23
    public static let keycapHeroSize: CGFloat = 48
    public static let keycapHeroDepth: CGFloat = 3
    public static let keycapHeroTilt: Double = 4
    public static let keycapHeroLift: CGFloat = 5
    public static let pressedScale: CGFloat = 0.983
    public static let pillPressedScale: CGFloat = 0.963

    // MARK: Settings

    public static let settingsWindow = CGSize(width: 680, height: 560)
    public static let sidebarWidth: CGFloat = 170
    public static let sidebarIconSize: CGFloat = 44
    public static let sidebarItemHeight: CGFloat = 36
    /// Space for the window controls, which sit over the sidebar.
    public static let sidebarTopInset: CGFloat = 44
    public static let settingsRowHeight: CGFloat = 42
    public static let settingsContentInset: CGFloat = 24
    public static let settingsReadingWidth: CGFloat = 340
    public static let themePreviewHeight: CGFloat = 66
    public static let choiceHeight: CGFloat = 40
    public static let menuBarPreviewHeight: CGFloat = 34
    public static let aboutIconSize: CGFloat = 120

    // MARK: Onboarding

    public static let onboardingSize = CGSize(width: 500, height: 580)
    public static let onboardingIconSize: CGFloat = 96
    public static let featureIconSize: CGFloat = 32
    public static let iconShadowRadius: CGFloat = 12
    public static let iconShadowOffset: CGFloat = 6
    public static let pageTransitionOffset: CGFloat = 24
}
