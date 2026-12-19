import NudgeCore
import SwiftUI

/// Move, Awake, Both as three pills. The selected pill inverts, and the fill slides between them.
/// VoiceOver sees a native picker with the full mode names.
public struct ModePicker: View {
    @Binding private var selection: ActivityMode
    @Namespace private var namespace
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(selection: Binding<ActivityMode>) {
        _selection = selection
    }

    public var body: some View {
        HStack(spacing: Spacing.small - 2) {
            ForEach(ActivityMode.allCases, id: \.self) { mode in
                ModePill(mode: mode, isSelected: mode == selection, namespace: namespace) {
                    withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.selection)) {
                        selection = mode
                    }
                }
            }
        }
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityRepresentation {
            Picker(String.localized("Session mode"), selection: $selection) {
                ForEach(ActivityMode.allCases, id: \.self) { mode in
                    Text(mode.title).tag(mode)
                }
            }
        }
    }
}

private struct ModePill: View {
    let mode: ActivityMode
    let isSelected: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
        Button(action: action) {
            HStack(spacing: Spacing.small - 2) {
                Image(systemName: mode.symbolName)
                    .font(Typography.modeSymbol)
                Text(mode.shortTitle)
                    .font(Typography.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .foregroundStyle(isSelected ? Palette.canvas : isHovered ? Palette.primaryText : Palette.secondaryText)
            .frame(maxWidth: .infinity, minHeight: Metrics.modeHeight)
            .background {
                if isSelected {
                    shape
                        .fill(Palette.primaryText)
                        .shadow(color: Palette.shadow, radius: 3, y: 1)
                        .matchedGeometryEffect(id: "mode", in: namespace)
                }
            }
            .background(shape.fill(isSelected ? .clear : isHovered ? Palette.nav : Palette.press))
            .contentShape(shape)
        }
        .buttonStyle(PressScaleButtonStyle())
        .help(mode.title)
        .onHover { isHovered = $0 }
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
    }
}

/// Shrinks a pill or tile slightly while pressed.
public struct PressScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? Metrics.pillPressedScale : 1)
            .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: configuration.isPressed)
    }
}
