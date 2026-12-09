import Foundation
import Testing
import UsoolContent

/// G1-45: no per-lesson layout code, and no lesson text in Swift.
@Suite("G1-45 renderer sources")
struct RendererSourceTests {
    private static var sourcesRoot: URL {
        PackFixture.root.appending(path: "ios/Packages/UsoolFeatures/Sources")
    }

    private static func swiftFiles() -> [URL] {
        let enumerator = FileManager.default.enumerator(at: sourcesRoot, includingPropertiesForKeys: nil)
        return (enumerator?.allObjects as? [URL] ?? []).filter { $0.pathExtension == "swift" }
    }

    private func sources() throws -> [(name: String, text: String)] {
        let files = Self.swiftFiles()
        try #require(!files.isEmpty)
        return try files.map { ($0.lastPathComponent, try String(contentsOf: $0, encoding: .utf8)) }
    }

    @Test("G1-45 no lesson id literal appears in the renderer sources")
    func noLessonIdLiterals() throws {
        let lessonIdLiteral = try Regex(#""[1-7]\.[0-9]{1,2}""#)
        for source in try sources() {
            #expect(source.text.firstMatch(of: lessonIdLiteral) == nil, "\(source.name) names a lesson id")
        }
    }

    @Test("G1-45 no lesson id, stage id or title from the pack appears in the sources")
    func noPackTextInSources() throws {
        let store = try PackFixture.store()
        let all = try sources().map(\.text).joined(separator: "\n")
        let literal = try Regex(#""(?:[^"\\\n]|\\.)*""#)
        let literals = Set(all.matches(of: literal).map { String(all[$0.range]) })
        for lesson in store.lessons {
            #expect(!literals.contains("\"\(lesson.id)\""), "lesson id \(lesson.id)")
            #expect(!all.contains(lesson.title), "lesson title \(lesson.title)")
            #expect(!all.contains(lesson.slug), "lesson slug \(lesson.slug)")
        }
        for stage in store.stages {
            #expect(!literals.contains("\"\(stage.id)\""), "stage id \(stage.id)")
            #expect(!literals.contains { $0.contains(stage.title) }, "stage title \(stage.title)")
        }
    }

    @Test("G1-45 no Arabic letters appear in the sources")
    func noArabicInSources() throws {
        for source in try sources() {
            let hasArabic = source.text.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
            #expect(!hasArabic, "\(source.name) contains Arabic")
        }
    }
}
