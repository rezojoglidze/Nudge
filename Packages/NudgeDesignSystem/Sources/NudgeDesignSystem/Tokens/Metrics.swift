import CoreGraphics

public enum Spacing {
    public static let xxSmall: CGFloat = 2
    public static let xSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 16
    public static let xLarge: CGFloat = 20
    public static let xxLarge: CGFloat = 28
}

public enum Radius {
    public static let small: CGFloat = 6
    public static let medium: CGFloat = 9
    public static let large: CGFloat = 12
    public static let xLarge: CGFloat = 18
}

/// Fixed component dimensions.
public enum Metrics {
    public static let popoverWidth: CGFloat = 352
    public static let ringDiameter: CGFloat = 92
    public static let ringLineWidth: CGFloat = 6
    public static let rowHeight: CGFloat = 34
    public static let rowIconWidth: CGFloat = 16
    public static let segmentHeight: CGFloat = 24
    public static let segmentPadding: CGFloat = 2
    public static let statusDotSize: CGFloat = 6
    public static let hairline: CGFloat = 0.5
    public static let primaryButtonHeight: CGFloat = 32
    public static let headerIconSize: CGFloat = 22
    public static let settingsWidth: CGFloat = 540
    public static let onboardingSize = CGSize(width: 500, height: 580)
    public static let onboardingIconSize: CGFloat = 96
    public static let featureIconSize: CGFloat = 32
    public static let tileSymbolHeight: CGFloat = 20
    public static let iconShadowRadius: CGFloat = 12
    public static let iconShadowOffset: CGFloat = 6
    public static let pageTransitionOffset: CGFloat = 24
}
