import SwiftUI

/// Semantic colors for state. A tone is always paired with text or a symbol, never color alone.
public enum StatusTone: Sendable {
    case neutral
    case active
    case calm
    case caution
    case critical

    public var color: Color {
        switch self {
        case .neutral: Palette.neutral
        case .active: Palette.accent
        case .calm: Palette.calm
        case .caution: Palette.caution
        case .critical: Palette.critical
        }
    }
}
