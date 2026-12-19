import NudgeCore
import SwiftUI

/// Subtle, Circle, Horizontal, Vertical as tall segments with a symbol over the name.
public struct MovementStylePicker: View {
    @Binding private var selection: MovementStyle

    public init(selection: Binding<MovementStyle>) {
        _selection = selection
    }

    public var body: some View {
        SegmentedPicker(
            .localized("Movement pattern"),
            options: MovementStyle.allCases,
            selection: $selection,
            selectedTint: Palette.accent,
            height: Metrics.patternHeight - Metrics.segmentPadding * 2,
            accessibilityName: \.title,
            help: \.previewDescription
        ) { style in
            VStack(spacing: Spacing.xSmall - 1) {
                Image(systemName: style.symbolName)
                    .font(Typography.patternSymbol)
                    .frame(height: Metrics.patternSymbolHeight)
                Text(style.title)
                    .font(Typography.pattern)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }
}

/// The distance slider with its value. Subtle hides it: that style always moves a single point.
public struct DistanceSlider: View {
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let label: String
    private let width: CGFloat
    private let onEditingEnded: () -> Void

    public init(
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        label: String,
        width: CGFloat = Metrics.distanceSliderWidth,
        onEditingEnded: @escaping () -> Void = {}
    ) {
        _value = value
        self.range = range
        self.label = label
        self.width = width
        self.onEditingEnded = onEditingEnded
    }

    public var body: some View {
        HStack(spacing: Spacing.small) {
            Slider(value: $value, in: range) {
                Text(String.localized("Distance"))
            } onEditingChanged: { editing in
                if !editing { onEditingEnded() }
            }
            .labelsHidden()
            .controlSize(.small)
            .tint(Palette.track)
            .frame(width: width)
            .accessibilityValue(label)
            Text(label)
                .font(Typography.numeric)
                .foregroundStyle(Palette.titleText)
                .frame(minWidth: Metrics.valueLabelWidth, alignment: .trailing)
                .contentTransition(.numericText())
                .accessibilityHidden(true)
        }
    }
}
