import AppKit

/// Settings and the actual menu extra use identical, template-only artwork.
public enum MenuBarIconRenderer {
    public static func image(symbolName: String, text: String?) -> NSImage {
        let symbol = makeSymbol(symbolName)
        guard let text, !text.isEmpty else {
            symbol.isTemplate = true
            return symbol
        }
        let symbolSize = symbol.size
        let textSize = makeText(text).size()
        let height = max(symbolSize.height, ceil(textSize.height))
        let size = NSSize(width: ceil(symbolSize.width + Spacing.xSmall + textSize.width), height: height)
        let image = NSImage(size: size, flipped: false) { _ in
            makeSymbol(symbolName).draw(in: NSRect(
                x: 0, y: (height - symbolSize.height) / 2,
                width: symbolSize.width, height: symbolSize.height
            ))
            makeText(text).draw(at: NSPoint(x: symbolSize.width + Spacing.xSmall, y: (height - textSize.height) / 2))
            return true
        }
        image.isTemplate = true
        return image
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
        let side: CGFloat = 18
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
        CGPoint(x: x * scale, y: y * scale)
    }
}
