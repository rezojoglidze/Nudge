import SwiftUI

/// The filled main action used before Liquid Glass (macOS 14–15).
public struct ProminentButtonStyle: ButtonStyle {
    private let tint: Color

    public init(tint: Color = Palette.accent) {
        self.tint = tint
    }

    public func makeBody(configuration: Configuration) -> some View {
        ProminentButton(configuration: configuration, tint: tint)
    }

    private struct ProminentButton: View {
        let configuration: Configuration
        let tint: Color
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(Typography.title)
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity, minHeight: Metrics.primaryButtonHeight)
                .background(
                    RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                        .fill(tint.gradient)
                        .brightness(isHovered && isEnabled ? 0.04 : 0)
                )
                .shadow(color: tint.opacity(0.25), radius: isHovered ? 6 : 3, y: 1)
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(configuration.isPressed ? 0.98 : 1)
                .animation(Motion.press, value: configuration.isPressed)
                .animation(Motion.press, value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// A square button with a soft fill, for secondary icon actions such as Stop.
public struct SoftIconButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        SoftIconButton(configuration: configuration)
    }

    private struct SoftIconButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(Typography.title)
                .foregroundStyle(.primary)
                .frame(width: Metrics.primaryButtonHeight + Spacing.small, height: Metrics.primaryButtonHeight)
                .background(
                    RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                        .fill(configuration.isPressed ? Palette.pressedFill : isHovered ? Palette.hoverFill : Palette.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                        .strokeBorder(Palette.surfaceStroke, lineWidth: Metrics.hairline)
                )
                .opacity(isEnabled ? 1 : 0.4)
                .animation(Motion.press, value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// A borderless button that reveals a soft background on hover. Used for footer and inline actions.
public struct QuietButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        QuietButton(configuration: configuration)
    }

    private struct QuietButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(Typography.label)
                .foregroundStyle(isHovered && isEnabled ? .primary : .secondary)
                .padding(.horizontal, Spacing.small)
                .padding(.vertical, Spacing.xSmall)
                .background(
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .fill(configuration.isPressed ? Palette.pressedFill : isHovered ? Palette.hoverFill : .clear)
                )
                .contentShape(Rectangle())
                .opacity(isEnabled ? 1 : 0.4)
                .animation(Motion.press, value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

extension View {
    /// The main call to action: Liquid Glass on macOS 26 and later, a filled button before.
    @ViewBuilder
    public func primaryActionStyle(tint: Color = Palette.accent) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            buttonStyle(.glassProminent)
                .tint(tint)
                .controlSize(.large)
        } else {
            buttonStyle(ProminentButtonStyle(tint: tint))
        }
        #else
        buttonStyle(ProminentButtonStyle(tint: tint))
        #endif
    }

    /// A secondary icon action next to the main button: Liquid Glass on macOS 26 and later.
    @ViewBuilder
    public func secondaryActionStyle() -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            buttonStyle(.glass)
                .controlSize(.large)
        } else {
            buttonStyle(SoftIconButtonStyle())
        }
        #else
        buttonStyle(SoftIconButtonStyle())
        #endif
    }
}
