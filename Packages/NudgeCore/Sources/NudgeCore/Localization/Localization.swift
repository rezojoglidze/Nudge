import Foundation
import Observation
import os

/// The language of Nudge's own text. The composition root sets it from preferences at launch and on
/// every change; everything else only reads it.
///
/// It is ambient, like `Locale.current`, because every layer formats text and threading a language
/// through each formatter would touch every view. It is observable, so a SwiftUI body or
/// `withObservationTracking` that reads a localized string re-evaluates when the language changes,
/// without restarting the app.
public enum Localization {
    public static var language: AppLanguage {
        get { state.language }
        set { state.language = newValue }
    }

    /// The chosen language with the person's regional formats. Use it for dates, durations and numbers.
    public static var locale: Locale { state.locale }

    /// Looks `key` up in `bundle`'s string catalog in the chosen language, falling back to English.
    public static func string(_ key: String.LocalizationValue, bundle: Bundle) -> String {
        string(key, bundle: bundle, locale: locale)
    }

    /// Looks `key` up in a specific language, independent of the chosen one.
    public static func string(_ key: String.LocalizationValue, bundle: Bundle, language: AppLanguage) -> String {
        string(key, bundle: bundle, locale: language.locale())
    }

    private static func string(_ key: String.LocalizationValue, bundle: Bundle, locale: Locale) -> String {
        String(localized: LocalizedStringResource(key, locale: locale, bundle: .atURL(bundle.bundleURL)))
    }

    private static let state = LanguageState()
}

/// Thread-safe, because text is also formatted off the main actor, and observable by hand, because
/// `@Observable` can't synthesize a lock-protected property.
private final class LanguageState: Observable, Sendable {
    private struct Selection {
        var language: AppLanguage
        var locale: Locale
    }

    private let registrar = ObservationRegistrar()
    private let selection = OSAllocatedUnfairLock(
        initialState: Selection(language: .default, locale: AppLanguage.default.locale())
    )

    var language: AppLanguage {
        get {
            registrar.access(self, keyPath: \.language)
            return selection.withLock { $0.language }
        }
        set {
            guard newValue != selection.withLock({ $0.language }) else { return }
            registrar.withMutation(of: self, keyPath: \.language) {
                selection.withLock { $0 = Selection(language: newValue, locale: newValue.locale()) }
            }
        }
    }

    var locale: Locale {
        registrar.access(self, keyPath: \.language)
        return selection.withLock { $0.locale }
    }
}
