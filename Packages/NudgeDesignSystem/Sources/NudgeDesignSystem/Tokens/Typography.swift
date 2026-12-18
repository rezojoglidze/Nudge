import SwiftUI

public enum Typography {
    public static let title = Font.system(size: 13, weight: .semibold)
    public static let body = Font.system(size: 13)
    public static let label = Font.system(size: 12, weight: .medium)
    public static let caption = Font.system(size: 11)
    public static let captionEmphasized = Font.system(size: 11, weight: .semibold)
    public static let sectionHeader = Font.system(size: 11, weight: .semibold)
    public static let countdown = Font.system(size: 34, weight: .medium).monospacedDigit()
    public static let heroTitle = Font.system(size: 20, weight: .semibold)
    public static let detail = Font.system(size: 12).monospacedDigit()
    public static let keycap = Font.system(size: 11, weight: .medium, design: .rounded)
    public static let displayTitle = Font.system(size: 26, weight: .bold)
    public static let displaySubtitle = Font.system(size: 14)
    public static let featureTitle = Font.system(size: 13, weight: .semibold)
    public static let rowSymbol = Font.system(size: 12, weight: .medium)
    public static let inlineSymbol = Font.system(size: 13, weight: .medium)
    public static let featureSymbol = Font.system(size: 15, weight: .medium)
    public static let tileSymbol = Font.system(size: 16, weight: .regular)
    public static let heroSymbol = Font.system(size: 22, weight: .medium)
    public static let sealSymbol = Font.system(size: 56)
}
