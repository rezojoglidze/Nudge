// Renders Nudge's app icon at every size macOS needs.
// Usage: xcrun swift Scripts/generate_icon.swift NudgeApp/Resources/Assets.xcassets/AppIcon.appiconset
import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

private let iconCanvas: CGFloat = 1024
private let iconBodySize: CGFloat = 824
private let iconCornerRadius: CGFloat = 185.4

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// The classic arrow pointer, drawn from scratch (tip at the top-left, in unit coordinates).
private struct PointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [CGPoint] = [
            CGPoint(x: 0.00, y: 0.00),
            CGPoint(x: 0.00, y: 0.76),
            CGPoint(x: 0.19, y: 0.595),
            CGPoint(x: 0.325, y: 0.90),
            CGPoint(x: 0.445, y: 0.85),
            CGPoint(x: 0.31, y: 0.55),
            CGPoint(x: 0.555, y: 0.55),
        ]
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) })
        path.closeSubpath()
        return path
    }
}

private struct MotionArc: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.minX, y: rect.minY), radius: radius, startAngle: .degrees(160), endAngle: .degrees(250), clockwise: false)
        return path
    }
}

private struct NudgeIcon: View {
    private let pointerSize: CGFloat = 430
    private let tip = CGPoint(x: 432, y: 300)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: iconCornerRadius, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x34D6BA), Color(hex: 0x0B7A68)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: iconCornerRadius, style: .continuous)
                        .fill(RadialGradient(colors: [.white.opacity(0.30), .clear], center: UnitPoint(x: 0.28, y: 0.12), startRadius: 0, endRadius: 620))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: iconCornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.22), lineWidth: 3)
                )
                .frame(width: iconBodySize, height: iconBodySize)
                .shadow(color: .black.opacity(0.3), radius: 22, y: 12)

            ZStack(alignment: .topLeading) {
                MotionArc(radius: 92)
                    .stroke(.white.opacity(0.75), style: StrokeStyle(lineWidth: 26, lineCap: .round))
                MotionArc(radius: 158)
                    .stroke(.white.opacity(0.4), style: StrokeStyle(lineWidth: 26, lineCap: .round))
                PointerShape()
                    .fill(.white)
                    .overlay(PointerShape().stroke(.white, style: StrokeStyle(lineWidth: 30, lineJoin: .round)))
                    .frame(width: pointerSize, height: pointerSize)
                    .compositingGroup()
                    .shadow(color: Color(hex: 0x053B33).opacity(0.45), radius: 18, x: 6, y: 14)
            }
            .frame(width: pointerSize, height: pointerSize, alignment: .topLeading)
            .position(x: tip.x + pointerSize / 2, y: tip.y + pointerSize / 2)
        }
        .frame(width: iconCanvas, height: iconCanvas)
    }
}

private let outputs: [(file: String, pixels: Int)] = [
    ("icon_16.png", 16), ("icon_32.png", 32), ("icon_64.png", 64), ("icon_128.png", 128),
    ("icon_256.png", 256), ("icon_512.png", 512), ("icon_1024.png", 1024),
]

@MainActor
private func render(to directory: URL) throws {
    for output in outputs {
        let renderer = ImageRenderer(content: NudgeIcon())
        renderer.scale = CGFloat(output.pixels) / iconCanvas
        guard let image = renderer.cgImage else { throw CocoaError(.fileWriteUnknown) }
        let url = directory.appendingPathComponent(output.file)
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
        print("wrote \(output.file) (\(image.width)×\(image.height))")
    }
}

guard CommandLine.arguments.count == 2 else {
    print("usage: generate_icon.swift <AppIcon.appiconset directory>")
    exit(1)
}
let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try MainActor.assumeIsolated { try render(to: directory) }
