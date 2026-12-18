import SwiftUI

/// A tinted explanation with an optional row of actions. Warnings explain what's blocked and how to
/// recover; information explains what a setting does right now.
public struct Callout<Actions: View>: View {
    public enum Kind: Sendable {
        case information
        case warning
    }

    private let kind: Kind
    private let title: String?
    private let message: String
    private let systemImage: String?
    private let actions: Actions

    public init(
        _ kind: Kind = .information,
        title: String? = nil,
        message: String,
        systemImage: String? = nil,
        @ViewBuilder actions: () -> Actions
    ) {
        self.kind = kind
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.actions = actions()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
        VStack(alignment: .leading, spacing: Spacing.xSmall - 1) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(Typography.supportingEmphasized)
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: Spacing.xSmall - 1) {
                    if let title {
                        Text(title)
                            .font(Typography.labelEmphasized)
                            .foregroundStyle(tint)
                    }
                    Text(message)
                        .font(Typography.supporting)
                        .foregroundStyle(kind == .warning ? Palette.caution : Palette.titleText)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack(spacing: Spacing.xSmall) {
                actions
            }
            .padding(.leading, -Spacing.small + 2)
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small + 2)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(kind == .warning ? Palette.cautionWash : Palette.accentWash))
        .accessibilityElement(children: .contain)
    }

    private var tint: Color {
        kind == .warning ? Palette.caution : Palette.accent
    }
}

extension Callout where Actions == EmptyView {
    public init(_ kind: Kind = .information, title: String? = nil, message: String, systemImage: String? = nil) {
        self.init(kind, title: title, message: message, systemImage: systemImage) { EmptyView() }
    }
}
