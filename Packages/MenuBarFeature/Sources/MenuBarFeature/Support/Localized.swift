import Foundation
import NudgeCore

extension String {
    /// Text from this module's string catalog, in the language chosen in Settings.
    static func localized(_ key: String.LocalizationValue) -> String {
        Localization.string(key, bundle: .module)
    }
}
