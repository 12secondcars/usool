import Foundation

/// Strings that join two finished parts ("Iman · 16 words", "Qiblah, 54.6 degrees ... . The Kaʿbah is ... away").
/// The joining punctuation has no letters, so it cannot be its own catalog key (Xcode cannot derive a symbol name
/// from it): these strings have an explicit key, and the English text lives in `Localizable.xcstrings` like any other.
enum UsoolCatalog {
    /// The string for `key` in the UsoolUI String Catalog, with `defaultValue`'s arguments filled in.
    static func string(_ key: StaticString, defaultValue: String.LocalizationValue, locale: Locale) -> String {
        var resource = LocalizedStringResource(
            key, defaultValue: defaultValue, bundle: .atURL(Bundle.module.bundleURL)
        )
        resource.locale = locale
        return String(localized: resource)
    }
}
