import Foundation

/// Screen copy from the app's string catalog (`ios/Usool/Resources/Localizable.xcstrings`, docs/09 §7). Keys hold
/// named placeholders such as `{n}`, filled by `callAsFunction(_:_:)`. A missing key returns the key itself, so a gap
/// shows in a test or a snapshot instead of a blank.
public struct AppCopy: Sendable {
    private let lookup: @Sendable (String) -> String?

    public init(lookup: @escaping @Sendable (String) -> String?) {
        self.lookup = lookup
    }

    /// The compiled catalog in the app bundle.
    public static let main = AppCopy { key in
        let missing = "\u{0}missing"
        let value = Bundle.main.localizedString(forKey: key, value: missing, table: "Localizable")
        return value == missing ? nil : value
    }

    /// The catalog's source JSON (tests and previews read the same file the app compiles).
    public static func catalog(json data: Data, language: String = "en") throws -> AppCopy {
        let file = try JSONDecoder().decode(CatalogFile.self, from: data)
        let values = file.strings.compactMapValues { $0.localizations?[language]?.stringUnit?.value }
        return AppCopy { values[$0] }
    }

    public func has(_ key: String) -> Bool { lookup(key) != nil }

    public func callAsFunction(_ key: String, _ values: [String: String] = [:]) -> String {
        guard var text = lookup(key) else { return key }
        for (name, value) in values {
            text = text.replacingOccurrences(of: "{\(name)}", with: value)
        }
        return text
    }
}

private struct CatalogFile: Decodable {
    let strings: [String: CatalogEntry]
}

private struct CatalogEntry: Decodable {
    let localizations: [String: CatalogLocalization]?
}

private struct CatalogLocalization: Decodable {
    let stringUnit: CatalogUnit?
}

private struct CatalogUnit: Decodable {
    let value: String?
}
