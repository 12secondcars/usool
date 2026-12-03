import SwiftUI
import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// G1-45: a smoke snapshot per article and guide lesson at the default size. One parameterised test; the lesson
/// list and every word on screen come from the pack.
@MainActor
@Suite("G1-45 lesson snapshots")
struct LessonSnapshotTests {
    @Test("G1-45 the pack has article and guide lessons to snapshot")
    func hasLessons() {
        #expect(PackFixture.articleAndGuideIds.count > 1)
    }

    @Test("G1-45 article and guide lesson renders from the pack", arguments: PackFixture.articleAndGuideIds)
    func smokeSnapshot(lessonId: String) throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lesson(id: lessonId))
        let context = LessonContext(store: store, lesson: lesson)
        assertSnapshot(
            of: LessonRenderer(lesson: lesson, context: context, settings: .init()),
            name: "lesson_\(lessonId)"
        )
    }

    /// Show Arabic is a setting handed in, not global state: the same lesson with it off must differ, and the
    /// default must be unchanged by having rendered the other one.
    @Test("G1-45 Show Arabic off is rendered from the injected setting and leaves the default untouched")
    func showArabicIsInjected() throws {
        let store = try PackFixture.store()
        let lesson = try #require(
            store.lessons.first { $0.template == .guide && $0.blocks.contains { $0.type == .phrase } }
        )
        let context = LessonContext(store: store, lesson: lesson)
        let shown = SnapshotRenderer.render(
            LessonRenderer(lesson: lesson, context: context, settings: .init(showArabic: true))
        )
        let off = SnapshotRenderer.render(
            LessonRenderer(lesson: lesson, context: context, settings: .init(showArabic: false))
        )
        let onAgain = SnapshotRenderer.render(
            LessonRenderer(lesson: lesson, context: context, settings: .init(showArabic: true))
        )
        #expect(shown != nil && off != nil)
        #expect(shown != off)
        #expect(shown == onAgain)
        assertSnapshot(
            of: LessonRenderer(lesson: lesson, context: context, settings: .init(showArabic: false)),
            name: "lesson_\(lesson.id)_arabic_hidden"
        )
    }

    /// The first blocks of the guide, because a whole lesson at AX3 is taller than an image can be.
    @Test("G1-45 the opening of a guide stays readable at accessibility text size 3")
    func accessibilitySize() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lessons.first { $0.template == .guide })
        let opening = BlockList(
            presentations: lesson.blocks.prefix(4).map(BlockPresentation.init), settings: .init(), openLink: { _ in }
        )
        assertSnapshot(
            of: SharedBlockList(blocks: opening).padding(20), name: "lesson_\(lesson.id)_opening", size: .ax3
        )
    }
}
