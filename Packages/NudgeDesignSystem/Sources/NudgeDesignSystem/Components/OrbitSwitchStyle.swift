import SwiftUI

/// A switch in the Orbit palette. The label sits on the leading side and toggles too, like a native
/// form row. VoiceOver and Full Keyboard Access see a standard switch.
public struct OrbitSwitchStyle: ToggleStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        OrbitSwitchRow(configuration: configuration)
    }

    private struct OrbitSwitchRow: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            HStack(spacing: Spacing.small) {
                configuration.label
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: toggle)
                Button(action: toggle) {
                    OrbitSwitch(isOn: configuration.isOn)
                }
                .buttonStyle(.plain)
            }
            .opacity(isEnabled ? 1 : 0.45)
            .accessibilityRepresentation {
                Toggle(isOn: configuration.$isOn) { configuration.label }
            }
        }

        private func toggle() {
            guard isEnabled else { return }
            withAnimation(Motion.respecting(reduceMotion: reduceMotion, Motion.toggle)) {
                configuration.isOn.toggle()
            }
        }
    }
}

/// The track and knob, without behavior.
struct OrbitSwitch: View {
    let isOn: Bool
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var isHovered = false

    var body: some View {
        let travel = (Metrics.switchWidth - Metrics.switchKnob) / 2 - Spacing.xxSmall
        Capsule()
            .fill(isOn ? Palette.track : Palette.switchOff)
            .overlay(Capsule().strokeBorder(contrast == .increased ? Palette.line : .black.opacity(0.06), lineWidth: Metrics.hairline))
            .overlay {
                Circle()
                    .fill(isOn ? Palette.switchKnob : .white)
                    .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
                    .frame(width: Metrics.switchKnob, height: Metrics.switchKnob)
                    .offset(x: isOn ? travel : -travel)
            }
            .brightness(isHovered ? 0.04 : 0)
            .frame(width: Metrics.switchWidth, height: Metrics.switchHeight)
            .contentShape(Capsule())
            .onHover { isHovered = $0 }
    }
}
