import Foundation
import UsoolContent

/// The real content pack, read from the checkout (the same file the app bundles). Nothing in the lesson tests
/// writes lesson text: every string a test compares comes out of this pack.
enum PackFixture {
    /// `<repo>/ios/Packages/UsoolFeatures/Tests/UsoolFeaturesTests/Lesson/PackFixture.swift`, seven levels down.
    static let root: URL = {
        var url = URL(filePath: #filePath)
        for _ in 0..<7 {
            url.deleteLastPathComponent()
        }
        return url
    }()

    struct Missing: Error, CustomStringConvertible {
        let path: String
        var description: String { "\(path) is missing. Run `make content` to build and copy the pack." }
    }

    static func loadStore() throws -> ContentStore {
        func read(_ name: String) throws -> Data {
            let url = root.appending(path: "ios/Usool/Resources/\(name).json")
            guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
                throw Missing(path: url.path(percentEncoded: false))
            }
            return try Data(contentsOf: url)
        }
        let files = ContentPackFiles(pack: try read("content-pack"), manifest: try read("manifest"))
        let options = ContentDecodingOptions(unknownBlocks: .fail)
        return try ContentLoader.load(bundled: files, appVersion: "1.0.0", options: options).store
    }

    /// Loaded once; `nil` when the pack cannot be read (tests that need it then fail through `store()`).
    private static let cached = Result { try loadStore() }

    static func store() throws -> ContentStore { try cached.get() }

    /// Lesson ids whose template is `article` or `guide`, read from the pack, never typed.
    static var articleAndGuideIds: [String] {
        guard let store = try? cached.get() else { return [] }
        return store.lessons.filter { $0.template == .article || $0.template == .guide }.map(\.id)
    }
}
