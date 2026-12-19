import SwiftUI

/// The peach-to-rose-to-lilac action. The gradient is wider than the button and slides on hover.
public struct PrimaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        PrimaryButton(configuration: configuration)
    }

    private struct PrimaryButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var isHovered = false

        private static let gradientOverscan: CGFloat = 1.5

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
            configuration.label
                .font(Typography.primaryAction)
                .tracking(Typography.primaryActionTracking)
                .lineLimit(1)
                .minimumScaleFactor(Metrics.actionLabelMinimumScale)
                .foregroundStyle(Palette.onAccent)
                .frame(maxWidth: .infinity, minHeight: Metrics.primaryButtonHeight)
                .background {
                    GeometryReader { geometry in
                        Palette.action
                            .frame(width: geometry.size.width * Self.gradientOverscan)
                            .offset(x: isHovered && isEnabled ? -geometry.size.width * (Self.gradientOverscan - 1) : 0)
                            .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.gradient), value: isHovered)
                    }
                    .clipShape(shape)
                    .overlay(shape.strokeBorder(.white.opacity(0.22), lineWidth: Metrics.hairline).blendMode(.overlay))
                    .brightness(configuration.isPressed ? -0.07 : isHovered && isEnabled ? 0.03 : 0)
                    .shadow(color: isHovered && isEnabled ? Palette.glow : .clear, radius: 6, y: 2)
                }
                .contentShape(shape)
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(configuration.isPressed && !reduceMotion ? Metrics.pressedScale : 1)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: configuration.isPressed)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// A quieter action beside the primary one. A destructive role turns it red on hover.
public struct SecondaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        SecondaryButton(configuration: configuration)
    }

    private struct SecondaryButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var isHovered = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
            let destructiveHover = isHovered && configuration.role == .destructive
            configuration.label
                .font(Typography.primaryAction)
                .tracking(Typography.primaryActionTracking)
                .lineLimit(1)
                .minimumScaleFactor(Metrics.actionLabelMinimumScale)
                .foregroundStyle(destructiveHover ? Palette.critical : Palette.titleText)
                .frame(maxWidth: .infinity, minHeight: Metrics.primaryButtonHeight)
                .background(shape.fill(destructiveHover ? Palette.critical.opacity(0.1) : isHovered ? Palette.nav : Palette.press))
                .overlay(shape.strokeBorder(Palette.line, lineWidth: Metrics.hairline))
                .contentShape(shape)
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(configuration.isPressed && !reduceMotion ? Metrics.pressedScale : 1)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: configuration.isPressed)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// A square symbol button for headers and illustrations.
public struct ToolButtonStyle: ButtonStyle {
    private let foreground: Color?
    private let hoverFill: Color

    public init(foreground: Color? = nil, hoverFill: Color = Palette.press) {
        self.foreground = foreground
        self.hoverFill = hoverFill
    }

    public func makeBody(configuration: Configuration) -> some View {
        ToolButton(configuration: configuration, foreground: foreground, hoverFill: hoverFill)
    }

    private struct ToolButton: View {
        let configuration: Configuration
        let foreground: Color?
        let hoverFill: Color
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var isHovered = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.small + 1, style: .continuous)
            configuration.label
                .font(Typography.toolSymbol)
                .foregroundStyle(foreground ?? (isHovered ? Palette.primaryText : Palette.secondaryText))
                .frame(width: Metrics.toolButtonSize, height: Metrics.toolButtonSize)
                .background(shape.fill(isHovered || configuration.isPressed ? hoverFill : .clear))
                .contentShape(shape)
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(configuration.isPressed && !reduceMotion ? Metrics.pillPressedScale : 1)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: configuration.isPressed)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// Inline text actions: "Edit interval", "Use Awake", "Restore default shortcut".
public struct TextActionButtonStyle: ButtonStyle {
    private let tint: Color

    public init(tint: Color = Palette.accent) {
        self.tint = tint
    }

    public func makeBody(configuration: Configuration) -> some View {
        TextActionButton(configuration: configuration, tint: tint)
    }

    private struct TextActionButton: View {
        let configuration: Configuration
        let tint: Color
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var isHovered = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
            configuration.label
                .font(Typography.button)
                .foregroundStyle(tint)
                .padding(.horizontal, Spacing.small - 2)
                .padding(.vertical, Spacing.xSmall)
                .frame(minHeight: Metrics.toolButtonSize - 2)
                .background(shape.fill(isHovered || configuration.isPressed ? Palette.press : .clear))
                .contentShape(shape)
                .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// A small filled button for row accessories: "Change…", "Done", "Allow Access…".
public struct MicroButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        MicroButton(configuration: configuration)
    }

    private struct MicroButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var isHovered = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.small - 1, style: .continuous)
            configuration.label
                .font(Typography.supportingEmphasized)
                .foregroundStyle(isHovered ? Palette.primaryText : Palette.titleText)
                .padding(.horizontal, Spacing.small + 2)
                .padding(.vertical, Spacing.xSmall + 1)
                .frame(minHeight: Metrics.keycapHeight + Spacing.xSmall)
                .background(shape.fill(isHovered || configuration.isPressed ? Palette.nav : Palette.press))
                .contentShape(shape)
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(configuration.isPressed && !reduceMotion ? Metrics.pillPressedScale : 1)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: configuration.isPressed)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// A borderless button that reveals a soft background on hover. Used for onboarding's secondary actions.
public struct QuietButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        QuietButton(configuration: configuration)
    }

    private struct QuietButton: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(Typography.button)
                .foregroundStyle(isHovered && isEnabled ? Palette.primaryText : Palette.secondaryText)
                .padding(.horizontal, Spacing.small)
                .padding(.vertical, Spacing.xSmall)
                .background(
                    RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                        .fill(isHovered || configuration.isPressed ? Palette.press : .clear)
                )
                .contentShape(Rectangle())
                .opacity(isEnabled ? 1 : 0.4)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

extension View {
    public func primaryActionStyle() -> some View {
        buttonStyle(PrimaryButtonStyle())
    }

    public func secondaryActionStyle() -> some View {
        buttonStyle(SecondaryButtonStyle())
    }
}

/// The label of a menu that should look and respond like a `ToolButtonStyle` button.
public struct ToolMenuLabel: View {
    private let systemImage: String
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(systemImage: String) {
        self.systemImage = systemImage
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.small + 1, style: .continuous)
        Image(systemName: systemImage)
            .font(Typography.toolSymbol)
            .foregroundStyle(isHovered ? Palette.primaryText : Palette.secondaryText)
            .frame(width: Metrics.toolButtonSize, height: Metrics.toolButtonSize)
            .background(shape.fill(isHovered ? Palette.press : .clear))
            .contentShape(shape)
            .onHover { isHovered = $0 }
            .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
    }
}
