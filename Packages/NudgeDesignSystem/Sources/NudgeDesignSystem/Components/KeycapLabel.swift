import SwiftUI

/// A keyboard shortcut rendered as a subtle keycap.
public struct KeycapLabel: View {
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small - 1, style: .continuous)
        Text(text)
            .font(Typography.keycap)
            .foregroundStyle(.secondary)
            .padding(.horizontal, Spacing.small - 2)
            .padding(.vertical, Spacing.xxSmall)
            .background(shape.fill(Palette.surface))
            .overlay(shape.strokeBorder(Palette.surfaceStroke, lineWidth: Metrics.hairline))
    }
}
