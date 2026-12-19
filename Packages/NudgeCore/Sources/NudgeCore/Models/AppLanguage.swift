import Foundation

/// The languages Nudge's interface is translated into. English is the source language and the fallback
/// for anything a translation lacks.
public enum AppLanguage: String, CaseIterable, Codable, Sendable {
    case english = "en"
    case georgian = "ka"

    public static let `default` = AppLanguage.english

    /// Each language names itself, so people can find theirs whichever language is showing.
    public var nativeName: String {
        switch self {
        case .english: "English"
        case .georgian: "ქართული"
        }
    }

    /// This language with the person's region and 12- or 24-hour clock, so translated text keeps
    /// the date and number conventions they chose in System Settings.
    public func locale(basedOn base: Locale = .autoupdatingCurrent) -> Locale {
        var components = Locale.Components(locale: base)
        components.languageComponents.languageCode = Locale.LanguageCode(rawValue)
        components.languageComponents.script = nil
        components.hourCycle = base.hourCycle
        return Locale(components: components)
    }
}
