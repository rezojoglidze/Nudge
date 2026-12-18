import SwiftUI

/// A card of grouped rows, used in Settings. Rows are separated with `PanelDivider`.
public struct Panel<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.large + 1, style: .continuous)
        VStack(spacing: 0) {
            content
        }
        .padding(.horizontal, Spacing.medium + 2)
        .background(shape.fill(Palette.card))
        .overlay(shape.strokeBorder(Palette.line, lineWidth: Metrics.hairline))
        .shadow(color: .black.opacity(0.02), radius: 1, y: 1)
    }
}

/// A row: optional leading symbol, a title with an optional detail line, and a trailing accessory.
public struct PanelRow<Accessory: View>: View {
    private let title: String
    private let detail: String?
    private let systemImage: String?
    private let minHeight: CGFloat
    private let accessory: Accessory

    public init(
        _ title: String,
        detail: String? = nil,
        systemImage: String? = nil,
        minHeight: CGFloat = Metrics.rowHeight,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
        self.minHeight = minHeight
        self.accessory = accessory()
    }

    public var body: some View {
        HStack(spacing: Spacing.small + 2) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(Typography.rowSymbol)
                    .foregroundStyle(Palette.secondaryText)
                    .frame(width: Metrics.rowIconWidth)
                    .accessibilityHidden(true)
            }
            RowText(title: title, detail: detail)
            Spacer(minLength: Spacing.small)
            accessory
        }
        .padding(.vertical, Spacing.small - 2)
        .frame(minHeight: minHeight)
    }
}

/// A row whose whole content is a switch. The title and detail are the switch's label.
public struct ToggleRow: View {
    private let title: String
    private let detail: String?
    private let systemImage: String?
    private let minHeight: CGFloat
    @Binding private var isOn: Bool

    public init(
        _ title: String,
        detail: String? = nil,
        systemImage: String? = nil,
        minHeight: CGFloat = Metrics.rowHeight,
        isOn: Binding<Bool>
    ) {
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
        self.minHeight = minHeight
        _isOn = isOn
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: Spacing.small + 2) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(Typography.rowSymbol)
                        .foregroundStyle(Palette.secondaryText)
                        .frame(width: Metrics.rowIconWidth)
                        .accessibilityHidden(true)
                }
                RowText(title: title, detail: detail)
            }
        }
        .toggleStyle(OrbitSwitchStyle())
        .padding(.vertical, Spacing.small - 2)
        .frame(minHeight: minHeight)
    }
}

struct RowText: View {
    let title: String
    let detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(title)
                .font(Typography.label)
                .foregroundStyle(Palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let detail {
                Text(detail)
                    .font(Typography.supporting)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A hairline between rows.
public struct PanelDivider: View {
    private let leadingInset: CGFloat

    public init(leadingInset: CGFloat = 0) {
        self.leadingInset = leadingInset
    }

    public var body: some View {
        Rectangle()
            .fill(Palette.line)
            .frame(height: Metrics.hairline)
            .padding(.leading, leadingInset)
            .accessibilityHidden(true)
    }
}

/// A heading above a group of controls.
public struct SectionHeader: View {
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        Text(title)
            .font(Typography.sectionTitle)
            .foregroundStyle(Palette.titleText)
            .padding(.leading, Spacing.xxSmall)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Supporting text under a control or group.
public struct Footnote: View {
    private let text: String
    private let tone: StatusTone

    public init(_ text: String, tone: StatusTone = .neutral) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        Text(text)
            .font(Typography.supporting)
            .foregroundStyle(tone.color)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Spacing.xxSmall)
    }
}
