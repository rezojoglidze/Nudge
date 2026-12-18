import SwiftUI

/// The system font in one hierarchy. Values that change while visible use monospaced digits so the
/// layout never shifts as they tick.
public enum Typography {
    // MARK: Identity and titles

    /// "Nudge" beside the icon in the panel header.
    public static let brand = Font.system(size: 20, weight: .bold)
    public static let brandTracking: CGFloat = -0.9
    /// "Nudge" in the Settings sidebar.
    public static let sidebarBrand = Font.system(size: 17, weight: .bold)
    public static let pageTitle = Font.system(size: 24, weight: .semibold)
    public static let pageTitleTracking: CGFloat = -1
    /// The movement style name in the panel's illustration.
    public static let movementTitle = Font.system(size: 22, weight: .semibold)
    /// The same name in the larger Settings illustration.
    public static let movementTitleLarge = Font.system(size: 26, weight: .semibold)
    public static let movementTitleTracking: CGFloat = -1.1
    /// Live session state titles: "Waiting for idle", "Screen locked", "Session complete".
    public static let stateTitle = Font.system(size: 20, weight: .semibold)
    public static let stateTitleTracking: CGFloat = -0.6
    public static let displayTitle = Font.system(size: 26, weight: .bold)
    public static let displaySubtitle = Font.system(size: 14)

    // MARK: Text

    public static let sectionTitle = Font.system(size: 13, weight: .semibold)
    public static let label = Font.system(size: 13)
    public static let labelEmphasized = Font.system(size: 13, weight: .semibold)
    public static let supporting = Font.system(size: 12)
    public static let supportingEmphasized = Font.system(size: 12, weight: .semibold)
    public static let caption = Font.system(size: 11.5)
    /// Values chosen in a pair tile: "5 sec", "Until stopped".
    public static let pairValue = Font.system(size: 14, weight: .medium)
    /// Accent menu values at the end of a row: "1 minute", "20%".
    public static let pickerValue = Font.system(size: 13, weight: .semibold)
    public static let button = Font.system(size: 13, weight: .medium)
    public static let primaryAction = Font.system(size: 14, weight: .semibold)
    public static let primaryActionTracking: CGFloat = -0.25
    public static let segment = Font.system(size: 12.5, weight: .medium)
    public static let pattern = Font.system(size: 11.5, weight: .medium)
    public static let navigation = Font.system(size: 13)
    public static let status = Font.system(size: 12, weight: .semibold)

    // MARK: Numbers

    /// The live countdown in the panel.
    public static let countdown = Font.system(size: 37, weight: .medium).monospacedDigit()
    public static let countdownTracking: CGFloat = -1.6
    public static let numeric = Font.system(size: 13).monospacedDigit()
    public static let numericSupporting = Font.system(size: 12).monospacedDigit()
    public static let shortcutHint = Font.system(size: 12, weight: .semibold)
    public static let shortcutHintTracking: CGFloat = 0.6

    // MARK: Keycaps

    public static let keycap = Font.system(size: 12, weight: .semibold)
    public static let keycapHero = Font.system(size: 22, weight: .medium)

    // MARK: Symbols

    public static let toolSymbol = Font.system(size: 15, weight: .regular)
    public static let rowSymbol = Font.system(size: 14, weight: .regular)
    public static let inlineSymbol = Font.system(size: 12, weight: .semibold)
    public static let modeSymbol = Font.system(size: 14, weight: .regular)
    public static let patternSymbol = Font.system(size: 14, weight: .regular)
    public static let navigationSymbol = Font.system(size: 14, weight: .regular)
    public static let dialSymbol = Font.system(size: 27, weight: .regular)
    public static let awakeSymbol = Font.system(size: 30, weight: .regular)
    public static let emptyStateSymbol = Font.system(size: 30, weight: .regular)
    public static let featureSymbol = Font.system(size: 15, weight: .medium)
    public static let sealSymbol = Font.system(size: 56)
    public static let keyboardHeroSymbol = Font.system(size: 42, weight: .light)
}
