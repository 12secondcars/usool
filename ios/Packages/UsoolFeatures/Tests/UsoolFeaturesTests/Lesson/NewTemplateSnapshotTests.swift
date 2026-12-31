import SwiftUI
import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// G1-48: a smoke snapshot at the default size for each lesson that uses one of the four new templates. The lesson
/// list comes from the pack. The live slot is left empty, as it is until G3-11 and G3-13 fill it.
@MainActor
@Suite("G1-48 new template snapshots")
struct NewTemplateSnapshotTests {
    @Test("RendererAll49 the pack has lessons for every new template")
    func hasLessons() throws {
        let store = try PackFixture.store()
        for template in PackFixture.newTemplates {
            #expect(store.lessons.contains { $0.template == template }, "no lesson uses \(template.rawValue)")
        }
    }

    @Test(
        "RendererAll49 prayerSteps, schools, prayerTimes and zakat lessons render",
        arguments: PackFixture.newTemplateLessonIds
    )
    func smokeSnapshot(lessonId: String) throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lesson(id: lessonId))
        let context = LessonContext(store: store, lesson: lesson)
        assertSnapshot(
            of: LessonRenderer(lesson: lesson, context: context, settings: .init()),
            name: "lesson_\(lessonId)"
        )
    }

    /// G3-07: the lesson screen listens for blocks scrolling into view. Listening must not change the drawing, not
    /// even around a live slot that draws nothing.
    @Test(
        "G3-07 listening for blocks scrolling into view draws the lesson the same",
        arguments: PackFixture.newTemplateLessonIds + ["1.1", "1.3"]
    )
    func listeningDrawsTheSame(lessonId: String) throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lesson(id: lessonId))
        let context = LessonContext(store: store, lesson: lesson)
        let quiet = SnapshotRenderer.render(LessonRenderer(lesson: lesson, context: context, settings: .init()))
        let listening = SnapshotRenderer.render(LessonRenderer(
            lesson: lesson, context: context, settings: .init(),
            actions: LessonRenderActions(blockReached: { _ in })
        ))
        #expect(quiet != nil)
        #expect(quiet == listening)
    }

    @Test("RendererAll49 the school comparison highlights the injected school and nothing else")
    func userSchoolIsInjected() throws {
        let store = try PackFixture.store()
        let lesson = try #require(
            store.lessons.first { $0.template == .zakat && $0.blocks.contains { $0.type == .schoolDiff } }
        )
        let context = LessonContext(store: store, lesson: lesson)
        let none = SnapshotRenderer.render(LessonRenderer(lesson: lesson, context: context, settings: .init()))
        let hanafi = SnapshotRenderer.render(
            LessonRenderer(lesson: lesson, context: context, settings: .init(userSchool: .hanafi))
        )
        let noneAgain = SnapshotRenderer.render(LessonRenderer(lesson: lesson, context: context, settings: .init()))
        #expect(none != nil && hanafi != nil)
        #expect(none != hanafi)
        #expect(none == noneAgain)
    }
}
