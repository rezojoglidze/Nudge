import NudgeCore
import SwiftUI

/// The geometry of an illustrated path, in a canonical space 124 points tall centered on the origin.
/// It's an idealized picture of what `MovementPathPlanner` does: Subtle is a tiny jiggle, Circle a loop,
/// Horizontal and Vertical an out-and-back line. Distance scales the shape so changes are visible.
enum OrbitPathGeometry {
    static let canvasHeight: CGFloat = 124
    static let canvasWidth: CGFloat = canvasHeight * 1.7
    /// How long the illuminated trail is, as a share of the path.
    static let trailLength: CGFloat = 0.33
    /// How far an out-and-back pass travels from its resting point, as a share of the line.
    static let sweep: CGFloat = 0.62
    /// A one-point move is invisible at any honest scale; draw the jiggle just large enough to see
    /// around the pointer, still far smaller than every other path.
    static let subtleScale: CGFloat = 2

    static func radius(distance: Int) -> CGFloat {
        let share = CGFloat(MovementDistance.clamped(points: distance).points) / CGFloat(MovementDistance.range.upperBound)
        return (0.35 + 0.65 * share) * (canvasHeight / 2 - 14)
    }

    static func path(style: MovementStyle, distance: Int) -> Path {
        let radius = radius(distance: distance)
        var path = Path()
        switch style {
        case .subtle:
            let jiggle = subtleScale
            path.move(to: CGPoint(x: -4 * jiggle, y: 0))
            path.addQuadCurve(to: CGPoint(x: 0, y: -5 * jiggle), control: CGPoint(x: -4 * jiggle, y: -6 * jiggle))
            path.addQuadCurve(to: CGPoint(x: 5 * jiggle, y: 0), control: CGPoint(x: 4 * jiggle, y: -4 * jiggle))
            path.addQuadCurve(to: CGPoint(x: 0, y: 5 * jiggle), control: CGPoint(x: 4 * jiggle, y: 5 * jiggle))
            path.addQuadCurve(to: CGPoint(x: -4 * jiggle, y: 0), control: CGPoint(x: -4 * jiggle, y: 5 * jiggle))
        case .circular:
            path.addArc(center: .zero, radius: radius, startAngle: .degrees(-90), endAngle: .degrees(270), clockwise: false)
        case .horizontal:
            let reach = radius * 1.42
            path.move(to: CGPoint(x: -reach, y: 0))
            path.addLine(to: CGPoint(x: reach, y: 0))
        case .vertical:
            path.move(to: CGPoint(x: 0, y: -radius))
            path.addLine(to: CGPoint(x: 0, y: radius))
        }
        return path
    }

    static func isLoop(_ style: MovementStyle) -> Bool {
        style == .subtle || style == .circular
    }

    /// Where the pointer rests between demonstrations, as a share of the path.
    static func restingPoint(_ style: MovementStyle) -> CGFloat {
        switch style {
        case .subtle: 0.34
        case .circular: 0.74
        case .horizontal: 0.77
        case .vertical: 0.65
        }
    }

    /// The pointer's position along the path for demonstration progress `k` from 0 to 1.
    /// Loops go once around; lines travel out and come back. Both end at the resting point.
    static func position(style: MovementStyle, progress k: CGFloat) -> CGFloat {
        let end = restingPoint(style)
        let clamped = min(max(k, 0), 1)
        if isLoop(style) {
            return (end + clamped).truncatingRemainder(dividingBy: 1)
        }
        return end - (0.5 - 0.5 * cos(clamped * 2 * .pi)) * sweep
    }

    /// The trail behind the pointer, wrapping across the start of a loop.
    static func trail(of path: Path, style: MovementStyle, at position: CGFloat) -> [Path] {
        let start = position - trailLength
        if start >= 0 { return [path.trimmedPath(from: start, to: position)] }
        guard isLoop(style) else { return [path.trimmedPath(from: 0, to: position)] }
        return [path.trimmedPath(from: 1 + start, to: 1), path.trimmedPath(from: 0, to: position)]
    }

    static func point(on path: Path, at position: CGFloat) -> CGPoint {
        guard position > 0 else { return path.trimmedPath(from: 0, to: 0.0001).currentPoint ?? .zero }
        return path.trimmedPath(from: 0, to: position).currentPoint ?? .zero
    }
}

/// Draws one frame of the illustrated path: a dashed route, an illuminated trail and a pointer.
/// It never touches the system pointer.
struct OrbitTraceCanvas: View {
    let style: MovementStyle
    let distance: Int
    let progress: CGFloat

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / OrbitPathGeometry.canvasWidth, size.height / OrbitPathGeometry.canvasHeight)
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: scale, y: scale)

            let path = OrbitPathGeometry.path(style: style, distance: distance)
            context.stroke(path, with: .color(Palette.Orbit.trace.opacity(0.56)),
                           style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [2.5, 4]))

            let position = OrbitPathGeometry.position(style: style, progress: progress)
            var glowing = context
            glowing.addFilter(.shadow(color: Palette.glow, radius: 3))
            for segment in OrbitPathGeometry.trail(of: path, style: style, at: position) {
                glowing.stroke(segment, with: .color(Palette.Orbit.trace), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
            }

            let tip = OrbitPathGeometry.point(on: path, at: position)
            var pointer = context
            pointer.translateBy(x: tip.x, y: tip.y)
            pointer.addFilter(.shadow(color: .black.opacity(0.4), radius: 2, y: 2))
            OrbitPointer.draw(in: &pointer)
        }
    }
}

/// The folded pointer from the app mark, small enough to ride the path.
enum OrbitPointer {
    static func draw(in context: inout GraphicsContext) {
        var outline = Path()
        outline.addLines([CGPoint(x: -4, y: -6), CGPoint(x: 12, y: 2), CGPoint(x: 4, y: 4), CGPoint(x: 1, y: 12)])
        outline.closeSubpath()
        context.fill(outline, with: .color(Palette.Orbit.pointer))
        context.stroke(outline, with: .color(Palette.Orbit.pointerStroke), style: StrokeStyle(lineWidth: 1.15, lineJoin: .round))
        var facet = Path()
        facet.addLines([CGPoint(x: -3, y: -4), CGPoint(x: 4, y: 3), CGPoint(x: 9, y: 2)])
        facet.closeSubpath()
        context.fill(facet, with: .color(Palette.Orbit.pointerFacet))
    }
}

/// Plays one demonstration when asked, then rests on the final frame. Under Reduce Motion it only shows
/// the final frame. Frames are produced only while a demonstration runs and the window is visible.
public struct OrbitTrace: View {
    private let style: MovementStyle
    private let distance: Int
    private let replayToken: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startedAt: Date?
    @State private var isVisible = false

    /// Changing `replayToken` plays the demonstration again. A new style always plays.
    public init(style: MovementStyle, distance: Int, replayToken: Int) {
        self.style = style
        self.distance = distance
        self.replayToken = replayToken
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: startedAt == nil)) { timeline in
            OrbitTraceCanvas(style: style, distance: distance, progress: progress(at: timeline.date))
                .onChange(of: timeline.date) { _, date in
                    if let startedAt, date.timeIntervalSince(startedAt) >= Motion.demonstrationDuration {
                        self.startedAt = nil
                    }
                }
        }
        .accessibilityHidden(true)
        .background(WindowVisibilityReader { isVisible = $0 })
        .onChange(of: style) { _, _ in play() }
        .onChange(of: replayToken) { _, _ in play() }
        .onChange(of: isVisible) { _, visible in if !visible { startedAt = nil } }
        .onChange(of: reduceMotion) { _, _ in startedAt = nil }
        .onDisappear { startedAt = nil }
    }

    private func progress(at date: Date) -> CGFloat {
        guard let startedAt else { return 1 }
        return CGFloat(min(1, date.timeIntervalSince(startedAt) / Motion.demonstrationDuration))
    }

    private func play() {
        guard isVisible, !reduceMotion else { return }
        startedAt = Date()
    }
}
