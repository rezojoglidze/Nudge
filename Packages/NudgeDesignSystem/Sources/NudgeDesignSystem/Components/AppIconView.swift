import AppKit
import SwiftUI

/// The application icon at a given size.
public struct AppIconView: View {
    private let size: CGFloat

    public init(size: CGFloat) {
        self.size = size
    }

    public var body: some View {
        Image(nsImage: NSApplication.shared.applicationIconImage)
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// The app icon beside "Nudge", with an optional caption underneath.
public struct BrandMark: View {
    private let iconSize: CGFloat
    private let font: Font
    private let caption: String?

    public init(iconSize: CGFloat = Metrics.headerIconSize, font: Font = Typography.brand, caption: String? = nil) {
        self.iconSize = iconSize
        self.font = font
        self.caption = caption
    }

    public var body: some View {
        HStack(spacing: Spacing.small - 1) {
            AppIconView(size: iconSize)
                .padding(Metrics.headerIconInset)
                .shadow(color: Palette.shadow, radius: 1, y: 1)
            VStack(alignment: .leading, spacing: 0) {
                Text("Nudge")
                    .font(font)
                    .tracking(Typography.brandTracking)
                    .foregroundStyle(Palette.primaryText)
                if let caption {
                    Text(caption)
                        .font(Typography.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
        }
        .padding(.leading, -Metrics.headerIconInset)
        .accessibilityElement(children: .combine)
    }
}
