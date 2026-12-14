import Foundation
import Testing

/// A String Catalog read from the source tree, so a test can check what a key holds (or that it is gone).
struct CatalogFile {
    private let strings: [String: Any]

    init(url: URL) throws {
        let data = try Data(contentsOf: url)
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        self.strings = try #require(root["strings"] as? [String: Any])
    }

    /// The English value of a key; nil when the key is missing or uses plural variations.
    func value(for key: String) -> String? {
        let entry = strings[key] as? [String: Any]
        let localizations = entry?["localizations"] as? [String: Any]
        let english = localizations?["en"] as? [String: Any]
        let unit = english?["stringUnit"] as? [String: Any]
        return unit?["value"] as? String
    }

    func contains(_ key: String) -> Bool { strings[key] != nil }

    private static func packageRoot(_ filePath: String) -> URL {
        URL(fileURLWithPath: filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    /// `UsoolUI`'s own catalog.
    static func uiCatalog(filePath: String = #filePath) throws -> CatalogFile {
        try CatalogFile(
            url: packageRoot(filePath).appendingPathComponent("Sources/UsoolUI/Resources/Localizable.xcstrings")
        )
    }

    /// The app's catalog, where the approved Today copy lives.
    static func appCatalog(filePath: String = #filePath) throws -> CatalogFile {
        try CatalogFile(
            url: packageRoot(filePath)
                .deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("Usool/Resources/Localizable.xcstrings")
        )
    }
}
