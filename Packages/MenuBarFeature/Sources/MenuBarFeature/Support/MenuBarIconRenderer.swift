import AppKit

/// Draws the status item: an SF Symbol, optionally followed by a countdown in monospaced digits so the
/// menu bar item never changes width while it ticks. The result is a template image, so macOS tints it.
enum MenuBarIconRenderer {
    static let symbolPointSize: CGFloat = 15
    static let textPointSize: CGFloat = 13
    static let spacing: CGFloat = 4

    static func image(symbolName: String, text: String?) -> NSImage {
        let symbol = makeSymbol(symbolName)
        guard let text, !text.isEmpty else {
            symbol.isTemplate = true
            return symbol
        }
        let symbolSize = symbol.size
        let textSize = makeText(text).size()
        let height = max(symbolSize.height, ceil(textSize.height))
        let size = NSSize(width: ceil(symbolSize.width + spacing + textSize.width), height: height)
        let image = NSImage(size: size, flipped: false) { _ in
            makeSymbol(symbolName).draw(in: NSRect(
                x: 0,
                y: (height - symbolSize.height) / 2,
                width: symbolSize.width,
                height: symbolSize.height
            ))
            makeText(text).draw(at: NSPoint(x: symbolSize.width + spacing, y: (height - textSize.height) / 2))
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func makeSymbol(_ name: String) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: symbolPointSize, weight: .regular)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(configuration) ?? NSImage()
    }

    private static func makeText(_ text: String) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: textPointSize, weight: .medium),
            .foregroundColor: NSColor.black,
        ])
    }
}
