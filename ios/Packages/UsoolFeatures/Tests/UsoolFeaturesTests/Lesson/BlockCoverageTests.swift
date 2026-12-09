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
                #expect(!presentation.isLive, "\(lesson.id) \(block.id) (\(block.type.rawValue)) has no view")
                let size = SnapshotRenderer.laidOutSize(of: LessonBlockView(presentation, settings: .init()))
                #expect((size?.height ?? 0) > 0, "\(lesson.id) \(block.id) (\(block.type.rawValue)) drew nothing")
            }
        }
    }

    @Test("G1-45 the live-data block types never occur in an article or a guide")
    func liveTypesStayOutOfArticlesAndGuides() throws {
        let store = try PackFixture.store()
        let inArticleOrGuide = store.lessons
            .filter { $0.template == .article || $0.template == .guide }
            .flatMap(\.blocks).map(\.type)
        #expect(Set(inArticleOrGuide).isDisjoint(with: BlockPresentation.liveTypes))
    }

    @Test("G1-45 every block type the pack uses is exercised by the real lessons")
    func everyOtherTypeOccursInThePack() throws {
        let store = try PackFixture.store()
        let used = Set(store.lessons.flatMap(\.blocks).map(\.type))
        // `BlockType.allCases` is the schema's list; a new type there must occur in the pack, never be skipped.
        let notInPack = Set(BlockType.allCases).subtracting(used)
        #expect(notInPack.isEmpty, "block types with a view but no lesson using them: \(notInPack)")
    }
}
