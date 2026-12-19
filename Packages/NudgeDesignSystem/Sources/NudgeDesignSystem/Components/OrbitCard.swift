import NudgeCore
import SwiftUI

/// The plum night sky behind the movement illustration: a diagonal gradient, a soft bloom and thin
/// orbital contour lines on the trailing side. Static, so it costs one draw.
public struct OrbitBackdrop: View {
    public init() {}

    public var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .trailing) {
                Palette.orbitGradient
                RadialGradient(
                    colors: [Palette.Orbit.bloom, .clear],
                    center: UnitPoint(x: 0.76, y: 0.7),
                    startRadius: 0,
                    endRadius: max(geometry.size.width, geometry.size.height) * 0.57
                )
                OrbitContours()
                    .frame(width: geometry.size.width * Metrics.orbitLinesShare)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Eighteen tilted ellipses, peach near the center and lilac further out.
struct OrbitContours: View {
    private static let viewBox = CGSize(width: 210, height: 140)
    private static let count = 18

    /// Both layers hug the trailing edge. Locate the trace midpoint in the contour canvas,
    /// independent of the aspect-fill scale used to draw the rings.
    static func center(in size: CGSize) -> CGPoint {
        let traceWidth = size.width * Metrics.orbitTraceShare / Metrics.orbitLinesShare
        return CGPoint(x: size.width - traceWidth / 2, y: size.height / 2)
    }

    var body: some View {
        Canvas { context, size in
            let scale = max(size.width / Self.viewBox.width, size.height / Self.viewBox.height)
            let center = Self.center(in: size)
            context.translateBy(x: center.x, y: center.y)
            context.scaleBy(x: scale, y: scale)
            for index in 0..<Self.count {
                let step = CGFloat(index)
                let size = CGSize(width: (62 + step * 3.8) * 2, height: (33 + step * 2.2) * 2)
                var ring = context
                ring.rotate(by: .degrees(-32 + Double(index) * 2))
                let ellipse = Path(ellipseIn: CGRect(origin: CGPoint(x: -size.width / 2, y: -size.height / 2), size: size))
                let color = index < 10 ? Palette.Orbit.peachLine : Palette.Orbit.lilacLine
                ring.stroke(ellipse, with: .color(color.opacity(0.34 - step * 0.013)), lineWidth: 0.8)
            }
        }
    }
}

/// The movement illustration: what the pointer will do, with the path drawn on the trailing side.
/// `copy` fills the leading side; the trace is replayable and never moves the real pointer.
public struct OrbitCard<Copy: View>: View {
    private let style: MovementStyle
    private let distance: Int
    private let height: CGFloat
    private let replayToken: Int
    private let copy: Copy
    @State private var localReplays = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        style: MovementStyle,
        distance: Int,
        height: CGFloat = Metrics.orbitHeight,
        replayToken: Int = 0,
        @ViewBuilder copy: () -> Copy
    ) {
        self.style = style
        self.distance = distance
        self.height = height
        self.replayToken = replayToken
        self.copy = copy()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.xLarge, style: .continuous)
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                OrbitTrace(style: style, distance: distance, replayToken: replayToken &+ localReplays)
                    .frame(width: geometry.size.width * Metrics.orbitTraceShare)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                copy
                    .padding(.vertical, Spacing.medium)
                    .padding(.leading, Spacing.medium)
                    .frame(maxHeight: .infinity, alignment: .leading)
            }
        }
        .frame(height: height)
        .background(OrbitBackdrop())
        .overlay(alignment: .bottomTrailing) {
            if !reduceMotion {
                Button {
                    localReplays &+= 1
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(ToolButtonStyle(foreground: Palette.Orbit.control, hoverFill: .white.opacity(0.12)))
                .padding(Spacing.xSmall + 2)
                .help(String.localized("Replay the path. Your pointer stays still."))
                .accessibilityLabel(String.localized("Replay \(style.title.localizedLowercase) preview"))
                .accessibilityHint(String.localized("Shows the path without moving your pointer"))
            }
        }
        .clipShape(shape)
        .environment(\.colorScheme, .dark)
    }
}

/// The leading text of the orbit card: a caption, the style in large type, its distance and one action.
public struct OrbitCaption<Action: View>: View {
    private let style: MovementStyle
    private let distanceLabel: String
    private let titleFont: Font
    private let action: Action

    public init(style: MovementStyle, distanceLabel: String, titleFont: Font = Typography.movementTitle, @ViewBuilder action: () -> Action) {
        self.style = style
        self.distanceLabel = distanceLabel
        self.titleFont = titleFont
        self.action = action()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(String.localized("Pointer path"))
                .font(Typography.supporting)
                .foregroundStyle(Palette.Orbit.caption)
            Text(style.title)
                .font(titleFont)
                .tracking(Typography.movementTitleTracking)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(Palette.Orbit.title)
                .contentTransition(.opacity)
            Text(distanceLabel)
                .font(Typography.numericSupporting)
                .foregroundStyle(Palette.Orbit.caption)
                .contentTransition(.numericText())
            action
                .padding(.top, Spacing.xSmall)
        }
        .padding(.horizontal, Spacing.xSmall + 1)
    }
}

/// An orbit-card action that reads as a link: text, then a trailing symbol.
public struct OrbitLinkLabel: View {
    private let title: String
    private let systemImage: String

    public init(_ title: String, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(spacing: Spacing.xSmall - 1) {
            Text(title)
            Image(systemName: systemImage)
                .font(Typography.inlineSymbol)
                .contentTransition(.symbolEffect(.replace))
        }
        .font(Typography.supporting)
        .foregroundStyle(Palette.Orbit.link)
    }
}

/// Hover feedback for the copy area of an orbit card.
public struct OrbitCopyButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        OrbitCopyButton(configuration: configuration)
    }

    private struct OrbitCopyButton: View {
        let configuration: Configuration
        @State private var isHovered = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
            configuration.label
                .padding(.vertical, Spacing.xSmall)
                .background(shape.fill(isHovered || configuration.isPressed ? Palette.Orbit.hover : .clear))
                .contentShape(shape)
                .opacity(configuration.isPressed ? 0.8 : 1)
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.press), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

/// The Awake counterpart of the orbit card: no path, just what the session keeps awake.
public struct AwakeCard: View {
    private let detail: String

    public init(detail: String) {
        self.detail = detail
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.xLarge, style: .continuous)
        HStack(spacing: Spacing.medium) {
            Image(systemName: "cup.and.saucer")
                .font(Typography.awakeSymbol)
                .foregroundStyle(Palette.Orbit.title)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(String.localized("Keep Mac awake"))
                    .font(Typography.stateTitle)
                    .tracking(Typography.stateTitleTracking)
                    .foregroundStyle(Palette.Orbit.title)
                Text(detail)
                    .font(Typography.supporting)
                    .foregroundStyle(Palette.Orbit.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Spacing.xLarge)
        .frame(maxWidth: .infinity, minHeight: Metrics.orbitHeight)
        .background(OrbitBackdrop())
        .clipShape(shape)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }
}
