import SwiftUI

/// The live session dial. Progress decreases toward zero; each tick animates linearly so the ring sweeps
/// continuously, and a reset settles back. With no progress, a single dot marks where it will start.
/// Honors Reduce Motion.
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
                .stroke(Palette.ringTrack, lineWidth: Metrics.dialLineWidth)
            Circle()
                .trim(from: 0, to: displayedProgress)
                .stroke(tint, style: StrokeStyle(lineWidth: Metrics.dialLineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if displayedProgress == 0 {
                Circle()
                    .fill(tint)
                    .frame(width: Metrics.dialDotSize, height: Metrics.dialDotSize)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .offset(y: -Metrics.dialDotSize / 2)
                    .transition(.opacity)
            }
            content
        }
        .padding(Metrics.dialLineWidth / 2)
        .frame(width: Metrics.dialDiameter, height: Metrics.dialDiameter)
        .animation(Motion.respecting(reduceMotion: reduceMotion, Motion.value), value: tint)
        .onChange(of: progress) { oldValue, newValue in
            let animation = newValue < oldValue ? Motion.tick : Motion.value
            withAnimation(Motion.respecting(reduceMotion: reduceMotion, animation)) {
                displayedProgress = newValue
            }
        }
        .accessibilityHidden(true)
    }
}
