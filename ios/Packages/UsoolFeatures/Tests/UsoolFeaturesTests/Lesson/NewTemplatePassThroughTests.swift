import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// G1-48: the new block kinds reach their components with the pack's strings, byte for byte. Every expected value
/// is read from the pack in the same test; the only strings typed here are neutral placeholders.
@Suite("G1-48 pass-through of the new block kinds")
struct NewTemplatePassThroughTests {
    private func sameBytes(_ lhs: String, _ rhs: String) -> Bool { Array(lhs.utf8) == Array(rhs.utf8) }

    @Test("G1-48 the four imams on the card are the pack's imams, in order, unchanged")
    func imams() throws {
        let store = try PackFixture.store()
        let lesson = try #require(store.lessons.first { $0.blocks.contains { $0.type == .imams } })
        let context = LessonContext(store: store, lesson: lesson)
        #expect(context.imams == store.pack.imams)
        #expect(!context.imams.isEmpty)
        for (shown, pack) in zip(context.imams, store.pack.imams) {
            #expect(sameBytes(shown.arabic, pack.arabic) && sameBytes(shown.name, pack.name))
            #expect(sameBytes(shown.dates, pack.dates) && sameBytes(shown.text, pack.text))
        }
    }

    @Test("G1-48 each imam draws with its own school, mapped from the pack's school id")
    func imamSchools() throws {
        let store = try PackFixture.store()
        for imam in store.pack.imams {
            let school = BlockPresentation.school(imam.school)
            #expect(String(describing: school) == imam.school.rawValue)
        }
    }

    @Test("G1-48 recipients reach the grid as the pack's title and categories")
    func recipients() throws {
        let store = try PackFixture.store()
        var checked = 0
        for case let .recipients(pack) in store.lessons.flatMap(\.blocks) {
            guard case let .recipients(title, items) = BlockPresentation(.recipients(pack)) else {
                Issue.record("recipients did not map to the grid")
                continue
            }
            #expect(title == pack.title && items == pack.items)
            checked += 1
        }
        #expect(checked > 0)
    }

    @Test("G1-48 a step's posture and its finished label reach the prayer step as the pack has them")
    func prayerSteps() throws {
        let store = try PackFixture.store()
        var checked = 0
        for case let .steps(pack) in store.lessons.flatMap(\.blocks) {
            guard case let .steps(_, steps) = BlockPresentation(.steps(pack)) else { continue }
            for (shown, source) in zip(steps, pack.steps) {
                #expect(shown.label == source.label)
                #expect(shown.posture == source.posture.flatMap { PrayerPosture(contentValue: $0.rawValue) })
                if let label = source.label, let shownLabel = shown.label { #expect(sameBytes(label, shownLabel)) }
                if source.posture != nil { checked += 1 }
            }
        }
        #expect(checked > 0)
    }

    @Test("G1-48 nisab and the calculator are slot-only; every other block has a component")
    func liveBlocks() throws {
        let store = try PackFixture.store()
        for block in store.lessons.flatMap(\.blocks) {
            switch BlockPresentation(block) {
            case let .live(type): #expect(type == block.type && BlockPresentation.liveTypes.contains(type))
            default: #expect(!BlockPresentation.liveTypes.contains(block.type))
            }
        }
    }

    @Test("G1-48 a table with the structure table's four columns maps to it, row text unchanged")
    func structureTable() throws {
        let store = try PackFixture.store()
        let tables = store.lessons.flatMap(\.blocks).compactMap { block -> TableBlock? in
            if case let .table(table) = block { table } else { nil }
        }
        let fourColumn = tables.filter { $0.columns.count == BlockPresentation.Table.structureColumnCount }
        try #require(!fourColumn.isEmpty)
        for pack in fourColumn {
            guard case let .table(shown) = BlockPresentation(.table(pack)),
                  let structure = shown.structure
            else {
                Issue.record("a four-column table did not map to the structure table")
                continue
            }
            #expect(structure.columns == pack.columns)
            #expect(structure.rows.map { [$0.prayer, $0.units, $0.firstTwo, $0.sittings] } == pack.rows)
        }
        for pack in tables where pack.columns.count != BlockPresentation.Table.structureColumnCount {
            guard case let .table(shown) = BlockPresentation(.table(pack)) else { continue }
            #expect(shown.structure == nil)
        }
    }

    @Test("G1-48 a word chip with no meaning keeps its label alone")
    func singleLabelWordChips() throws {
        let store = try PackFixture.store()
        var singles = 0
        for lesson in store.lessons {
            let context = LessonContext(store: store, lesson: lesson)
            for (shown, chip) in zip(context.words, lesson.wordChips ?? []) where !chip.label.contains(" · ") {
                #expect(shown.transliteration == chip.label && shown.meaning.isEmpty, "\(lesson.id)")
                singles += 1
            }
        }
        #expect(singles > 0, "the pack has single-label chips; none may end in a separator")
    }
}
