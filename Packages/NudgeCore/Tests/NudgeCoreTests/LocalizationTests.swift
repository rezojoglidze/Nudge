import Foundation
import Testing
@testable import NudgeCore

/// These tests pass an explicit language and never set `Localization.language`, which is shared by
/// every suite running in parallel.
@Suite("Localization")
struct LocalizationTests {
    @Test func englishIsTheDefaultLanguage() {
        #expect(NudgePreferences.default.language == .english)
    }

    @Test func languageSurvivesARoundTrip() throws {
        var preferences = NudgePreferences.default
        preferences.language = .georgian
        let decoded = try JSONDecoder().decode(NudgePreferences.self, from: JSONEncoder().encode(preferences))
        #expect(decoded.language == .georgian)
    }

    @Test func missingOrUnknownLanguageFallsBackToEnglish() throws {
        let encoded = try JSONEncoder().encode(NudgePreferences.default)
        var object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object["language"] = nil
        let missing = try JSONDecoder().decode(NudgePreferences.self, from: JSONSerialization.data(withJSONObject: object))
        object["language"] = "fr"
        let unknown = try JSONDecoder().decode(NudgePreferences.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(missing.language == .english)
        #expect(unknown.language == .english)
        #expect(unknown.appearance == .default)
    }

    @Test func localeKeepsTheRegionAndClock() {
        let base = Locale(identifier: "en_US@hours=h23")
        let locale = AppLanguage.georgian.locale(basedOn: base)
        #expect(locale.language.languageCode == .georgian)
        #expect(locale.region == .unitedStates)
        #expect(locale.hourCycle == base.hourCycle)
    }

    @Test func lookupsUseTheRequestedLanguage() {
        let key: String.LocalizationValue = "Choose a valid time of day."
        #expect(Localization.string(key, bundle: .module, language: .english) == "Choose a valid time of day.")
        #expect(Localization.string(key, bundle: .module, language: .georgian) == "აირჩიეთ სწორი დრო.")
    }

    @Test func interpolatedValuesFillTheTranslation() {
        let lower = 5, upper = 60
        let text = Localization.string(
            "Choose an interval between \(lower) seconds and \(upper) minutes.", bundle: .module, language: .georgian
        )
        #expect(text == "აირჩიეთ ინტერვალი 5 წამიდან 60 წუთამდე.")
    }

    @Test func everyCatalogEntryHasAGeorgianTranslation() throws {
        let repository = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../..").standardizedFileURL
        let catalogs = try FileManager.default.subpathsOfDirectory(atPath: repository.path)
            .filter { $0.hasSuffix("Resources/Localizable.xcstrings") && !$0.contains(".build/") }
        #expect(catalogs.count == 7)
        for path in catalogs {
            let data = try Data(contentsOf: repository.appending(path: path))
            let catalog = try JSONDecoder().decode(StringCatalog.self, from: data)
            #expect(!catalog.strings.isEmpty, "\(path) is empty")
            for (key, entry) in catalog.strings {
                #expect(entry.localizations?["ka"]?.isTranslated == true, "\(path): \(key)")
            }
        }
    }
}

/// The parts of an `.xcstrings` file the completeness check reads.
private struct StringCatalog: Decodable {
    struct Entry: Decodable {
        let localizations: [String: Localization]?
    }

    struct Localization: Decodable {
        struct Unit: Decodable {
            let state: String
            let value: String
        }

        struct Variant: Decodable {
            let stringUnit: Unit
        }

        let stringUnit: Unit?
        let variations: [String: [String: Variant]]?

        var isTranslated: Bool {
            if let stringUnit { return stringUnit.state == "translated" && !stringUnit.value.isEmpty }
            let variants = variations?.values.flatMap(\.values) ?? []
            return !variants.isEmpty && variants.allSatisfy { $0.stringUnit.state == "translated" }
        }
    }

    let strings: [String: Entry]
}
