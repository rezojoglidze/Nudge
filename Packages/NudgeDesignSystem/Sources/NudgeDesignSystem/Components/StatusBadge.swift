import SwiftUI

/// A compact capsule with a colored dot, used for the current state.
public struct StatusBadge: View {
    private let title: String
    private let tone: StatusTone

    public init(title: String, tone: StatusTone) {
        self.title = title
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: Spacing.xSmall + 1) {
            Circle()
                .fill(tone.color)
                .frame(width: Metrics.statusDotSize, height: Metrics.statusDotSize)
            Text(title)
                .font(Typography.captionEmphasized)
                .lineLimit(1)
        }
        .fixedSize()
        .foregroundStyle(tone.color)
        .padding(.horizontal, Spacing.small)
        .padding(.vertical, Spacing.xSmall - 1)
        .background(Capsule().fill(tone.color.opacity(0.14)))
        .animation(Motion.smooth, value: title)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Status: \(title)"))
    }
}
