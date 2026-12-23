import SwiftUI

/// Every animation communicates a state change. Durations follow the Orbit specification.
public enum Motion {
    /// Button press and hover feedback.
    public static let press = Animation.easeOut(duration: 0.14)
    /// Moving to another Settings page or between setup and a live session.
    public static let page = Animation.easeOut(duration: 0.166)
    /// Switch knob travel, with a slight settle.
    public static let toggle = Animation.spring(duration: 0.18, bounce: 0.18)
    /// A selection indicator sliding to its new segment.
    public static let selection = Animation.snappy(duration: 0.2, extraBounce: 0)
    /// Rows that appear or disappear with a dependent setting.
    public static let reveal = Animation.timingCurve(0.2, 0.89, 0.32, 1, duration: 0.23)
    /// The gradient sliding under a hovered primary button.
    public static let gradient = Animation.easeInOut(duration: 0.46)
    /// One pass of the pointer along its illustrated path. It stays still afterward.
    public static let demonstrationDuration: Double = 1.08
    /// Linear over one second, so a countdown ring sweeps continuously between ticks.
    public static let tick = Animation.linear(duration: 1)
    /// Numeric text and ring resets.
    public static let value = Animation.smooth(duration: 0.26)
    public static let pageTransition = Animation.smooth(duration: 0.28)

    /// `nil` when Reduce Motion is on, so changes apply instantly.
    public static func respecting(reduceMotion: Bool, _ animation: Animation) -> Animation? {
        reduceMotion ? nil : animation
    }
}

extension AnyTransition {
    /// Dependent rows: fade with a short lift, or a plain fade under Reduce Motion.
    public static func reveal(reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -Spacing.xSmall))
    }

    /// A new page arrives with a small rise.
    public static func page(reduceMotion: Bool) -> AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(insertion: .opacity.combined(with: .offset(y: 3)), removal: .opacity)
    }

    /// A Settings page replaces the previous one at once and then rises in. Pages share their title position
    /// and have no background of their own, so fading the old one out would draw it over the new one.
    public static func settingsPage(reduceMotion: Bool) -> AnyTransition {
        .asymmetric(insertion: page(reduceMotion: reduceMotion), removal: .identity)
    }
}
