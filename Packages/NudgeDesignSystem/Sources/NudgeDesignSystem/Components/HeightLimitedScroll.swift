import SwiftUI

/// Sizes to its content until `limit`, then scrolls. A menu bar window can't grow past the screen,
/// so on a short display the setup scrolls while the actions outside it stay pinned. The bottom edge
/// fades while there's more to scroll to. Content that fits is laid out directly, so the window never
/// waits for a measurement to find its height.
public struct HeightLimitedScroll<Content: View>: View {
    private let limit: CGFloat
    private let content: Content
    @State private var contentHeight: CGFloat = 0

    public init(limit: CGFloat, @ViewBuilder content: () -> Content) {
        self.limit = limit
        self.content = content()
    }

    public var body: some View {
        if contentHeight > limit {
            ScrollView(.vertical) {
                measuredContent
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: limit)
            .mask {
                VStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: Spacing.medium)
                }
            }
        } else {
            measuredContent
        }
    }

    private var measuredContent: some View {
        content
            .fixedSize(horizontal: false, vertical: true)
            .background {
                GeometryReader { geometry in
                    Color.clear.preference(key: ContentHeightKey.self, value: geometry.size.height)
                }
            }
            .onPreferenceChange(ContentHeightKey.self) { contentHeight = $0 }
    }
}

private struct ContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
