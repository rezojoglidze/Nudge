import SwiftUI

/// A colored dot and a short state name, used beside the panel's header actions.
public struct StatusIndicator: View {
    private let title: String
    private let tone: StatusTone
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(title: String, tone: StatusTone) {
        self.title = title
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: Spacing.small - 2) {
            Circle()
                .fill(tone.color)
                .frame(width: Metrics.statusDotSize, height: Metrics.statusDotSize)
            Text(title)
                .font(Typography.status)
                .lineLimit(1)
                .contentTransition(.opacity)
        }
        .fixedSize()
        .foregroundStyle(tone.color)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.value), value: title)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String.localized("Status: \(title)"))
    }
}
