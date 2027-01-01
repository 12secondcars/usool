import SwiftUI
import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// H-61 (a), PRD §6.9: the prayer reference is its own template, drawn around the prayer structure table as frame 08b
/// draws it. The lesson is found by its template; no lesson id is written here.
@MainActor
@Suite("G3 prayer reference")
struct PrayerReferenceTests {
    private func structureTables(_ lesson: Lesson) -> [BlockPresentation] {
        lesson.blocks.map(BlockPresentation.init).filter {
            if case let .table(table) = $0 { table.structure != nil } else { false }
        }
    }

    @Test("one lesson in the pack is the prayer reference, and it carries the structure table")
    func theLessonCarriesTheTable() throws {
        let store = try PackFixture.store()
        let lessons = store.lessons.filter { $0.template == .prayerReference }
        try #require(lessons.count == 1)
        #expect(!structureTables(lessons[0]).isEmpty)
    }

    @Test("the prayer reference draws its structure table as the prayer structure table, not a plain table")
    func theTableIsThePrayerStructureTable() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lessons.first { $0.template == .prayerReference })
        let blocks = BlockList(presentations: structureTables(lesson), settings: .init())
        let reference = try #require(SnapshotRenderer.render(PrayerReferenceView(blocks: blocks)))
        let asArticle = try #require(SnapshotRenderer.render(ArticleTemplate(blocks: blocks)))
        let structure = try #require(SnapshotRenderer.render(SharedBlockList(blocks: blocks.treated(.prayer))))
        #expect(reference == structure)
        #expect(reference != asArticle)
    }
}
