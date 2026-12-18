import SwiftUI

/// A segmented control with a sliding selection on a recessed track. VoiceOver sees a native picker.
public struct SegmentedPicker<Value: Hashable, Label: View>: View {
    private let title: String
    private let options: [Value]
    @Binding private var selection: Value
    private let selectedTint: Color
    private let height: CGFloat
    private let accessibilityName: (Value) -> String
    private let help: (Value) -> String
    private let label: (Value) -> Label

    @Namespace private var namespace
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    public init(
        _ title: String,
        options: [Value],
        selection: Binding<Value>,
        selectedTint: Color = Palette.primaryText,
        height: CGFloat = Metrics.segmentHeight,
        accessibilityName: @escaping (Value) -> String,
        help: ((Value) -> String)? = nil,
        @ViewBuilder label: @escaping (Value) -> Label
    ) {
        self.title = title
        self.options = options
        _selection = selection
        self.selectedTint = selectedTint
        self.height = height
        self.accessibilityName = accessibilityName
        self.help = help ?? accessibilityName
        self.label = label
    }

    public var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            ForEach(options, id: \.self) { option in
                SegmentButton(
                    isSelected: option == selection,
                    selectedTint: selectedTint,
                    height: height,
                    namespace: namespace,
                    highlightsSelection: contrast == .increased
                ) {
                    withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.selection)) {
                        selection = option
                    }
                } label: {
                    label(option)
                }
                .help(help(option))
            }
        }
        .padding(Metrics.segmentPadding)
        .background(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous).fill(Palette.rail))
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityRepresentation {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(accessibilityName(option)).tag(option)
                }
            }
        }
    }
}

private struct SegmentButton<Label: View>: View {
    let isSelected: Bool
    let selectedTint: Color
    let height: CGFloat
    let namespace: Namespace.ID
    let highlightsSelection: Bool
    let action: () -> Void
    @ViewBuilder let label: () -> Label
    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small - 1, style: .continuous)
        Button(action: action) {
            label()
                .font(Typography.segment)
                .foregroundStyle(isSelected ? selectedTint : isHovered ? Palette.primaryText : Palette.secondaryText)
                .frame(maxWidth: .infinity, minHeight: height)
                .background {
                    if isSelected {
                        shape
                            .fill(Palette.selected)
                            .overlay {
                                if highlightsSelection { shape.strokeBorder(Palette.accent, lineWidth: Metrics.hairline) }
                            }
                            .shadow(color: Palette.shadow, radius: 2, y: 1)
                            .matchedGeometryEffect(id: "selection", in: namespace)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

extension SegmentedPicker where Label == Text {
    public init(
        _ title: String,
        options: [Value],
        selection: Binding<Value>,
        text: @escaping (Value) -> String
    ) {
        self.init(title, options: options, selection: selection, accessibilityName: text) { Text(text($0)) }
    }
}
