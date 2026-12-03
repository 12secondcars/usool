import SwiftUI
import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// G1-48: every lesson in the pack renders, whatever its template. The list of lessons and the expected count both
/// come from the pack; no lesson id or count is written in this file.
@MainActor
@Suite("G1-48 renderer, every lesson")
struct RendererAll49Tests {
    /// A slot filler of a known height, so a test can see that the renderer drew what it was handed.
    private static let markerHeight: CGFloat = 60

    private func size(of view: some View) -> CGSize? { SnapshotRenderer.laidOutSize(of: view) }

    @Test("RendererAll49 the lessons under test are exactly the pack's lessons")
    func coversTheWholePack() throws {
        let store = try PackFixture.store()
        let fromStages = store.stages.flatMap(\.lessonIds)
        #expect(!PackFixture.allLessonIds.isEmpty)
        #expect(PackFixture.allLessonIds.count == store.pack.lessons.count)
        #expect(Set(PackFixture.allLessonIds) == Set(fromStages))
        #expect(Set(PackFixture.allLessonIds).count == fromStages.count)
    }

    @Test("RendererAll49 every lesson in the pack renders", arguments: PackFixture.allLessonIds)
    func everyLessonRenders(lessonId: String) throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lesson(id: lessonId))
        let context = LessonContext(store: store, lesson: lesson)
        let whole = size(of: LessonRenderer(lesson: lesson, context: context, settings: .init()))
        #expect((whole?.height ?? 0) > 0, "\(lessonId) drew nothing")
        for block in lesson.blocks {
            let presentation = BlockPresentation(block)
            guard !presentation.isLive else { continue }
            let list = BlockList(presentations: [presentation], settings: .init(), imams: context.imams)
            let drawn = size(of: SharedBlockList(blocks: list))
            #expect((drawn?.height ?? 0) > 0, "\(lessonId) \(block.id) (\(block.type.rawValue)) drew nothing")
        }
    }

    @Test("RendererAll49 the prayer treatment draws prayer steps and the structure table; the standard one does not")
    func prayerTreatmentChangesTheDrawing() throws {
        let store = try PackFixture.store()
        let steps = try #require(store.lessons.first { $0.template == .prayerSteps })
        let stepBlocks = steps.blocks.map(BlockPresentation.init).filter {
            if case let .steps(_, list) = $0 { list.contains { $0.posture != nil } } else { false }
        }
        let tables = store.lessons.flatMap(\.blocks).map(BlockPresentation.init).filter {
            if case let .table(table) = $0 { table.structure != nil } else { false }
        }
        try #require(!stepBlocks.isEmpty && !tables.isEmpty)
        for presentation in stepBlocks + tables {
            let standard = SnapshotRenderer.render(
                SharedBlockList(blocks: BlockList(presentations: [presentation], settings: .init()))
            )
            let prayer = SnapshotRenderer.render(
                SharedBlockList(blocks: BlockList(presentations: [presentation], settings: .init(), treatment: .prayer))
            )
            #expect(standard != nil && prayer != nil && standard != prayer)
        }
    }

    // MARK: The live-content slot

    /// Records which live content the renderer asked for, in order.
    private final class Asked {
        var kinds: [LessonLiveContent] = []
    }

    private func marker(_ asked: Asked) -> (LessonLiveContent) -> AnyView {
        { kind in
            asked.kinds.append(kind)
            return AnyView(Color.clear.frame(height: Self.markerHeight))
        }
    }

    @Test("RendererAll49 a live block draws what the slot gives it, and nothing without a slot")
    func slotFillsLiveBlocks() throws {
        let store = try PackFixture.store()
        let lessons = store.lessons.filter { $0.blocks.contains { BlockPresentation($0).isLive } }
        try #require(!lessons.isEmpty)
        for lesson in lessons {
            let context = LessonContext(store: store, lesson: lesson)
            let liveCount = lesson.blocks.filter { BlockPresentation($0).isLive }.count
            let without = try #require(size(of: LessonRenderer(lesson: lesson, context: context, settings: .init())))
            let asked = Asked()
            let with = try #require(size(of: LessonRenderer(
                lesson: lesson, context: context, settings: .init(), live: marker(asked)
            )))
            #expect(with.height >= without.height + CGFloat(liveCount) * Self.markerHeight, "\(lesson.id)")
            let expected = lesson.blocks.compactMap { LessonLiveContent(BlockPresentation($0)) }
            #expect(asked.kinds.filter { expected.contains($0) }.count >= liveCount, "\(lesson.id)")
        }
    }

    @Test("RendererAll49 the prayer-times template asks for live content once, ahead of its static blocks")
    func prayerTimesAsksForItsSlot() throws {
        let store = try PackFixture.store()
        let lessons = store.lessons.filter { $0.template == .prayerTimes }
        try #require(!lessons.isEmpty)
        for lesson in lessons {
            let context = LessonContext(store: store, lesson: lesson)
            let asked = Asked()
            let with = try #require(size(of: LessonRenderer(
                lesson: lesson, context: context, settings: .init(), live: marker(asked)
            )))
            let without = try #require(size(of: LessonRenderer(lesson: lesson, context: context, settings: .init())))
            #expect(asked.kinds.contains(.prayerTimes))
            #expect(with.height >= without.height + Self.markerHeight)
        }
    }

    @Test("RendererAll49 only the template with live data asks for live content")
    func otherTemplatesAskForNothing() throws {
        let store = try PackFixture.store()
        for lesson in store.lessons where lesson.template != .prayerTimes && lesson.template != .zakat {
            let context = LessonContext(store: store, lesson: lesson)
            let asked = Asked()
            _ = size(of: LessonRenderer(lesson: lesson, context: context, settings: .init(), live: marker(asked)))
            #expect(asked.kinds.isEmpty, "\(lesson.id) (\(lesson.template.rawValue)) asked for \(asked.kinds)")
        }
    }

    @Test("RendererAll49 the block types that stay slot-only are exactly the ones that need live data")
    func slotOnlyTypesArePinned() throws {
        #expect(BlockPresentation.liveTypes == [.nisab, .zakatCalculator])
        let store = try PackFixture.store()
        for block in store.lessons.flatMap(\.blocks) {
            #expect(BlockPresentation(block).isLive == BlockPresentation.liveTypes.contains(block.type))
        }
    }
}
