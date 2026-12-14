import Foundation
import Testing

/// Reads an English string out of a String Catalog on disk by its key, so a test never types the copy it checks.
enum CatalogReader {
    /// The UsoolUI catalog, found from this file's place in the package.
    static var usoolUI: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { url.deleteLastPathComponent() }  // this file, SnapshotSupport, UsoolUIComponentTests, Tests
        return url.appendingPathComponent("Sources/UsoolUI/Resources/Localizable.xcstrings")
    }

    /// The app catalog, found from this file's place in the repository.
    static var app: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }  // ... then UsoolUI and Packages: up to ios
        return url.appendingPathComponent("Usool/Resources/Localizable.xcstrings")
    }

    static func strings(at url: URL) throws -> [String: [String: Any]] {
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        return try #require(catalog?["strings"] as? [String: [String: Any]])
    }

    /// The English value of `key`.
    static func english(_ key: String, in strings: [String: [String: Any]]) throws -> String {
        let localizations = try #require(strings[key]?["localizations"] as? [String: Any], "no entry for \(key)")
        let english = try #require((localizations["en"] as? [String: Any])?["stringUnit"] as? [String: Any])
        return try #require(english["value"] as? String)
    }

    /// The English value of `key`, or nil when the key is missing or uses plural variations.
    static func value(for key: String, in strings: [String: [String: Any]]) -> String? {
        let english = ((strings[key]?["localizations"] as? [String: Any])?["en"] as? [String: Any])
        return (english?["stringUnit"] as? [String: Any])?["value"] as? String
    }

    static func contains(_ key: String, in strings: [String: [String: Any]]) -> Bool { strings[key] != nil }
}
