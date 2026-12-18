import AppKit

/// Settings and the actual menu extra use identical, template-only artwork.
public enum MenuBarIconRenderer {
    public static func image(symbolName: String, text: String?) -> NSImage {
        let side = Metrics.menuBarGlyphSize
        let label = text.flatMap { $0.isEmpty ? nil : $0 }
        let textSize = label.map { makeText($0).size() } ?? .zero
        let textX = side + Spacing.xSmall
        let width = label == nil ? side : textX + ceil(textSize.width)
        let height = max(side, ceil(textSize.height))
        let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
            let symbol = makeSymbol(symbolName)
            let rect = glyphRect(for: symbol.size, height: height)
            symbol.draw(in: rect)
            if let label {
                makeText(label).draw(at: NSPoint(x: textX, y: (height - textSize.height) / 2))
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    /// Keep a stable slot when the state changes from the Orbit mark to an SF Symbol.
    static func glyphRect(for size: CGSize, height: CGFloat) -> CGRect {
        let side = Metrics.menuBarGlyphSize
        guard size.width > 0, size.height > 0 else { return .zero }
        let scale = min(1, side / max(size.width, size.height))
        let width = size.width * scale
        let drawnHeight = size.height * scale
        return CGRect(x: (side - width) / 2, y: (height - drawnHeight) / 2, width: width, height: drawnHeight)
    }

    private static func makeSymbol(_ name: String) -> NSImage {
        if name == "cursorarrow" || name == "cursorarrow.motionlines" {
            return mark(moving: name == "cursorarrow.motionlines")
        }
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(configuration) ?? NSImage()
    }

    /// The Orbit template mark, drawn from its 20-point vector master: a folded pointer and, while a
    /// session moves it, the orbit arc beneath.
    private static func mark(moving: Bool) -> NSImage {
        let side = Metrics.menuBarGlyphSize
        return NSImage(size: NSSize(width: side, height: side), flipped: true) { _ in
            let scale = side / 20
            NSColor.black.setFill()
            let pointer = MarkPath(scale: scale)
            pointer.move(2.1, 3.2)
            pointer.quad(3.2, 2.1, control: 1.65, 1.65)
            pointer.line(17.4, 7.3)
            pointer.quad(17.4, 8.5, control: 18.9, 7.9)
            pointer.line(11.5, 10.5)
            pointer.quad(10, 11.9, control: 10.5, 10.8)
            pointer.line(8.45, 15.9)
            pointer.quad(7.25, 15.9, control: 7.8, 17.45)
            pointer.path.close()
            pointer.path.fill()
            if moving {
                let arc = MarkPath(scale: scale)
                arc.move(10.2, 16.8)
                arc.line(11.5, 13.7)
                arc.quad(17.8, 11.5, control: 15.4, 14.3)
                arc.quad(10.2, 16.8, control: 16.3, 17.4)
                arc.path.close()
                arc.path.fill()
            }
            return true
        }
    }

    private static func makeText(_ text: String) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium),
            .foregroundColor: NSColor.black,
        ])
    }
}

/// Builds a scaled path from SVG-style commands, converting quadratic curves to cubic ones.
private final class MarkPath {
    let path = NSBezierPath()
    private let scale: CGFloat

    init(scale: CGFloat) {
        self.scale = scale
    }

    func move(_ x: CGFloat, _ y: CGFloat) {
        path.move(to: point(x, y))
    }

    func line(_ x: CGFloat, _ y: CGFloat) {
        path.line(to: point(x, y))
    }

    func quad(_ x: CGFloat, _ y: CGFloat, control cx: CGFloat, _ cy: CGFloat) {
        let start = path.currentPoint
        let end = point(x, y)
        let control = point(cx, cy)
        path.curve(
            to: end,
            controlPoint1: CGPoint(x: start.x + 2 / 3 * (control.x - start.x), y: start.y + 2 / 3 * (control.y - start.y)),
            controlPoint2: CGPoint(x: end.x + 2 / 3 * (control.x - end.x), y: end.y + 2 / 3 * (control.y - end.y))
        )
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        // Same optical center as Docs/Brand/NudgeTemplate.svg, with or without the arc.
        CGPoint(x: (x - 0.075) * scale, y: (y + 0.6) * scale)
    }
}
