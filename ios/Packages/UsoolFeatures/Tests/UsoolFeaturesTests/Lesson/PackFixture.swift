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

    /// The templates G1-45 snapshots and times: `article`, `guide`, and `prayerReference` (lesson 3.6 was an article
    /// until H-61 (a), and keeps its snapshot and its open-time check).
    static let articleLikeTemplates: Set<Template> = [.article, .guide, .prayerReference]

    /// Lesson ids whose template is one of `articleLikeTemplates`, read from the pack, never typed.
    static var articleAndGuideIds: [String] {
        guard let store = try? cached.get() else { return [] }
        return store.lessons.filter { articleLikeTemplates.contains($0.template) }.map(\.id)
    }

    /// Every lesson id in the pack, in pack order, read from the pack and never typed.
    /// The lessons whose front matter has an `intro`.
    static var lessonsWithAnIntroIds: [String] {
        guard let store = try? cached.get() else { return [] }
        return store.lessons.filter { $0.intro != nil }.map(\.id)
    }

    static var allLessonIds: [String] {
        guard let store = try? cached.get() else { return [] }
        return store.lessons.map(\.id)
    }

    /// The templates G1-48 added; their lessons get their own smoke snapshots.
    static let newTemplates: Set<Template> = [.prayerSteps, .schools, .prayerTimes, .zakat]

    static var newTemplateLessonIds: [String] {
        guard let store = try? cached.get() else { return [] }
        return store.lessons.filter { newTemplates.contains($0.template) }.map(\.id)
    }
}
