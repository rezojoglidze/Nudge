import SwiftUI

/// A circular countdown. Progress decreases toward zero; each tick animates linearly so the ring sweeps
/// continuously, and a reset springs back. Honors Reduce Motion.
public struct CountdownRing<Content: View>: View {
    private let progress: Double
    private let tint: Color
    private let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var displayedProgress: Double

    public init(progress: Double, tint: Color, @ViewBuilder content: () -> Content) {
        let clamped = min(max(progress, 0), 1)
        self.progress = clamped
        self.tint = tint
        self.content = content()
        _displayedProgress = State(initialValue: clamped)
    }

    public var body: some View {
        ZStack {
            Circle()
                .stroke(Palette.ringTrack, lineWidth: Metrics.ringLineWidth)
            Circle()
                .trim(from: 0, to: displayedProgress)
                .stroke(tint, style: StrokeStyle(lineWidth: Metrics.ringLineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.smooth), value: tint)
            content
        }
        .padding(Metrics.ringLineWidth / 2)
        .frame(width: Metrics.ringDiameter, height: Metrics.ringDiameter)
        .onChange(of: progress) { oldValue, newValue in
            let animation = newValue < oldValue ? Motion.tick : Motion.smooth
            withAnimation(Motion.respecting(reduceMotion: reduceMotion, animation)) {
                displayedProgress = newValue
            }
        }
    }
}
