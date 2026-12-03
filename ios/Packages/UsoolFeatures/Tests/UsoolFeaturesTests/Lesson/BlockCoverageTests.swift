import SwiftUI
import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// G1-45: every block type that occurs in the real pack has a view and renders something.
@MainActor
@Suite("G1-45 block coverage")
struct BlockCoverageTests {
    @Test("G1-45 every block in every article and guide lesson maps to a component and renders non-empty")
    func everyArticleAndGuideBlockRenders() throws {
        let store = try PackFixture.store()
        let lessons = store.lessons.filter { $0.template == .article || $0.template == .guide }
        try #require(!lessons.isEmpty)
        for lesson in lessons {
            for block in lesson.blocks {
                let presentation = BlockPresentation(block)
                #expect(!presentation.isDeferred, "\(lesson.id) \(block.id) (\(block.type.rawValue)) has no view")
                let size = SnapshotRenderer.laidOutSize(of: LessonBlockView(presentation, settings: .init()))
                #expect((size?.height ?? 0) > 0, "\(lesson.id) \(block.id) (\(block.type.rawValue)) drew nothing")
            }
        }
    }

    @Test("G1-45 the only block types without a view yet are the three that belong to the G1-48 templates")
    func deferredTypesAreExactlyTheLiveTemplateBlocks() throws {
        #expect(BlockPresentation.deferredTypes == [.imams, .nisab, .zakatCalculator])
        let store = try PackFixture.store()
        let inArticleOrGuide = store.lessons
            .filter { $0.template == .article || $0.template == .guide }
            .flatMap(\.blocks).map(\.type)
        #expect(Set(inArticleOrGuide).isDisjoint(with: BlockPresentation.deferredTypes))
    }

    @Test("G1-45 every block type the pack uses outside the deferred three is exercised by the real lessons")
    func everyOtherTypeOccursInThePack() throws {
        let store = try PackFixture.store()
        let used = Set(store.lessons.flatMap(\.blocks).map(\.type))
        let expected = Set(BlockType.allCases).subtracting(BlockPresentation.deferredTypes)
        // `BlockType.allCases` is the schema's list; a new type there must either occur in the pack or be added
        // to this exemption on purpose, never silently skipped.
        let notInPack = expected.subtracting(used)
        #expect(notInPack.isEmpty, "block types with a view but no lesson using them: \(notInPack)")
    }

    @Test("G1-45 the shared block list renders every other template without crashing")
    func otherTemplatesRenderThroughTheSharedList() throws {
        let store = try PackFixture.store()
        let others = store.lessons.filter { $0.template != .article && $0.template != .guide }
        try #require(!others.isEmpty)
        for lesson in others {
            let context = LessonContext(store: store, lesson: lesson)
            let size = SnapshotRenderer.laidOutSize(
                of: LessonRenderer(lesson: lesson, context: context, settings: .init())
            )
            #expect((size?.height ?? 0) > 0, "\(lesson.id) (\(lesson.template.rawValue)) drew nothing")
        }
    }
}
