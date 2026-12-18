import SwiftUI

/// A segmented control with a sliding selection. VoiceOver sees a native picker.
public struct SegmentedPicker<Value: Hashable, Label: View>: View {
    private let title: String
    private let options: [Value]
    @Binding private var selection: Value
    private let accessibilityName: (Value) -> String
    private let label: (Value) -> Label

    @Namespace private var namespace
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ title: String,
        options: [Value],
        selection: Binding<Value>,
        accessibilityName: @escaping (Value) -> String,
        @ViewBuilder label: @escaping (Value) -> Label
    ) {
        self.title = title
        self.options = options
        _selection = selection
        self.accessibilityName = accessibilityName
        self.label = label
    }

    public var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            ForEach(options, id: \.self) { option in
                segment(for: option)
            }
        }
        .padding(Metrics.segmentPadding)
        .background(
            RoundedRectangle(cornerRadius: Radius.small + Metrics.segmentPadding, style: .continuous)
                .fill(Palette.segmentTrack)
        )
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityRepresentation {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.self) { option in
                    Text(accessibilityName(option)).tag(option)
                }
            }
        }
    }

    private func segment(for option: Value) -> some View {
        let isSelected = option == selection
        return Button {
            withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.snappy)) {
                selection = option
            }
        } label: {
            label(option)
                .font(Typography.label)
                .foregroundStyle(isSelected ? .primary : .secondary)
                .frame(maxWidth: .infinity, minHeight: Metrics.segmentHeight)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                            .fill(Palette.segmentThumb)
                            .shadow(color: Palette.shadow, radius: 1.5, y: 0.5)
                            .matchedGeometryEffect(id: "selection", in: namespace)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(accessibilityName(option))
    }
}

extension SegmentedPicker where Label == Text {
    public init(_ title: String, options: [Value], selection: Binding<Value>, text: @escaping (Value) -> String) {
        self.init(title, options: options, selection: selection, accessibilityName: text) { Text(text($0)) }
    }
}
