import SwiftUI

/// A grouped container for rows of controls.
public struct Panel<Content: View>: View {
    private let content: Content
    @Environment(\.colorSchemeContrast) private var contrast

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
        VStack(spacing: 0) {
            content
        }
        .background(shape.fill(Palette.surface))
        .overlay(
            shape.strokeBorder(
                contrast == .increased ? Palette.surfaceStrokeHighContrast : Palette.surfaceStroke,
                lineWidth: Metrics.hairline
            )
        )
    }
}

/// A labeled row with a leading symbol and a trailing control.
public struct PanelRow<Accessory: View>: View {
    private let title: String
    private let systemImage: String
    private let accessory: Accessory
    @Environment(\.isEnabled) private var isEnabled

    public init(_ title: String, systemImage: String, @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.systemImage = systemImage
        self.accessory = accessory()
    }

    public var body: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: systemImage)
                .font(Typography.rowSymbol)
                .foregroundStyle(.secondary)
                .frame(width: Metrics.rowIconWidth)
                .accessibilityHidden(true)
            Text(title)
                .font(Typography.body)
                .foregroundStyle(isEnabled ? .primary : .secondary)
                .lineLimit(1)
            Spacer(minLength: Spacing.small)
            accessory
        }
        .padding(.horizontal, Spacing.medium)
        .frame(minHeight: Metrics.rowHeight)
    }
}

/// A hairline between panel rows, inset to align with row titles.
public struct PanelDivider: View {
    public init() {}

    public var body: some View {
        Rectangle()
            .fill(Palette.surfaceStroke)
            .frame(height: Metrics.hairline)
            .padding(.leading, Spacing.medium + Metrics.rowIconWidth + Spacing.small)
    }
}

/// A small secondary heading above a group of controls.
public struct SectionHeader: View {
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        Text(title)
            .font(Typography.sectionHeader)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}
