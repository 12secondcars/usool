import Foundation
import SwiftUI
import Testing
import UsoolContent
import UsoolDesign
import UsoolUI
@testable import UsoolFeatures

/// G3-26: a lesson's `intro` (the paragraph the frames draw under "8 min read", `Schools.dc.html`) is on the screen.
/// Measured: each lesson with an intro is taller than the same lesson with the intro taken out, by at least the
/// intro's own height. The lessons come from the pack; no id is written here.
@MainActor
struct LessonIntroTests {
    private func height(of view: some View) -> CGFloat { SnapshotRenderer.laidOutSize(of: view)?.height ?? 0 }

    /// The same lesson with no intro, through the pack's own JSON shape.
    private func withoutIntro(_ lesson: Lesson) throws -> Lesson {
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(lesson)) as? [String: Any])
        object.removeValue(forKey: "intro")
        return try JSONDecoder().decode(Lesson.self, from: JSONSerialization.data(withJSONObject: object))
    }

    @Test func somePackLessonsHaveAnIntro() {
        #expect(!PackFixture.lessonsWithAnIntroIds.isEmpty)
    }

    @Test(arguments: PackFixture.lessonsWithAnIntroIds)
    func theIntroIsDrawn(lessonId: String) throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lesson(id: lessonId))
        let intro = try #require(lesson.intro)
        let context = LessonContext(store: store, lesson: lesson)
        let bare = try withoutIntro(lesson)
        #expect(bare.intro == nil && bare.blocks == lesson.blocks, "the copy differs in more than its intro")
        let with = height(of: LessonRenderer(lesson: lesson, context: context, settings: .init()))
        let without = height(of: LessonRenderer(lesson: bare, context: context, settings: .init()))
        let paragraph = height(of: RichText(intro).frame(width: SnapshotSettings.width - 2 * UsoolSpace.scale[10]))
        #expect(paragraph > 0)
        #expect(with - without >= paragraph - 1, "\(lessonId): \(with) with, \(without) without, intro \(paragraph)")
    }
}
