import SwiftUI

public enum Motion {
    public static let snappy = Animation.snappy(duration: 0.25)
    public static let smooth = Animation.smooth(duration: 0.35)
    public static let press = Animation.easeOut(duration: 0.12)
    /// Linear over one second, so a countdown ring sweeps continuously between ticks.
    public static let tick = Animation.linear(duration: 1)
    public static let pageTransition = Animation.smooth(duration: 0.4)

    /// `nil` when Reduce Motion is on, so changes apply instantly.
    public static func respecting(reduceMotion: Bool, _ animation: Animation) -> Animation? {
        reduceMotion ? nil : animation
    }
}
