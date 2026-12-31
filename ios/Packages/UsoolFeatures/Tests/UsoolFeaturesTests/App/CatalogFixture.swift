import Foundation
@testable import UsoolFeatures

/// The app's string catalog, read from the checkout (the file the app compiles). Screen tests compare against it, so
/// no screen string is typed in a test.
enum CatalogFixture {
    static var url: URL { PackFixture.root.appending(path: "ios/Usool/Resources/Localizable.xcstrings") }

    static func copy() throws -> AppCopy {
        try AppCopy.catalog(json: Data(contentsOf: url))
    }

    /// The English value for `key`, straight from the JSON, independent of `AppCopy`.
    static func value(of key: String) -> String? {
        guard let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let strings = root["strings"] as? [String: Any],
              let entry = strings[key] as? [String: Any],
              let localizations = entry["localizations"] as? [String: Any],
              let english = localizations["en"] as? [String: Any],
              let unit = english["stringUnit"] as? [String: Any] else { return nil }
        return unit["value"] as? String
    }
}
