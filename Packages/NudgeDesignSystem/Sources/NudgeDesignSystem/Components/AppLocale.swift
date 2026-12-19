import NudgeCore
import SwiftUI

extension View {
    /// Formats dates and system controls such as `DatePicker` in the language chosen in Settings, and
    /// follows it when it changes. Apply once at the root of each window.
    public func appLocale() -> some View {
        modifier(AppLocaleModifier())
    }
}

private struct AppLocaleModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.environment(\.locale, Localization.locale)
    }
}
