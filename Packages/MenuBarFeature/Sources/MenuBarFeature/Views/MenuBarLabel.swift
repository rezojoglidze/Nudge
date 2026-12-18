import SwiftUI

/// The status item content shown in the menu bar.
public struct MenuBarLabel: View {
    private let model: StatusItemModel

    public init(model: StatusItemModel) {
        self.model = model
    }

    public var body: some View {
        Image(nsImage: model.image)
            .accessibilityLabel(model.accessibilityLabel)
    }
}
