import Testing
import UsoolContent
import UsoolUI
@testable import UsoolFeatures

/// G1-45: the renderer hands the components exactly the strings the pack holds, byte for byte. Every expected
/// value is read from the pack in the same test.
@Suite("G1-45 pass-through")
struct PassThroughTests {
    private func blocks(_ store: ContentStore) -> [Block] { store.lessons.flatMap(\.blocks) }

    /// Equal as scalars, not just canonically equivalent, so a normalisation would be caught.
    private func sameBytes(_ lhs: String, _ rhs: String) -> Bool {
        Array(lhs.utf8) == Array(rhs.utf8)
    }

    @Test("G1-45 heading, paragraph, quote and callout strings reach the component unchanged")
    func textBlocks() throws {
        let store = try PackFixture.store()
        var checked = 0
        for block in blocks(store) {
            switch (block, BlockPresentation(block)) {
            case let (.heading(pack), .heading(text, _, kicker)):
                #expect(sameBytes(pack.text, text))
                #expect(pack.kicker == kicker)
                checked += 1
            case let (.paragraph(pack), .prose(text)):
                #expect(sameBytes(pack.text, text))
                checked += 1
            case let (.quote(pack), .quote(text, reference)):
                #expect(sameBytes(pack.text, text) && sameBytes(pack.ref, reference))
                checked += 1
            case let (.callout(pack), .callout(title, text, _)):
                #expect(pack.title == title)
                #expect(sameBytes(pack.text, text))
                checked += 1
            default:
                break
            }
        }
        #expect(checked > 0)
    }

    @Test("G1-45 Arabic, transliteration and English of phrases and verses reach the component unchanged")
    func arabicBlocks() throws {
        let store = try PackFixture.store()
        var checked = 0
        for block in blocks(store) {
            switch (block, BlockPresentation(block)) {
            case let (.phrase(pack), .phrase(_, arabic, transliteration, english, source)):
                #expect(sameBytes(pack.arabic, arabic))
                #expect(sameBytes(pack.translit, transliteration))
                #expect(sameBytes(pack.english, english))
                #expect(pack.source == source)
                checked += 1
            case let (.quran(pack), .quran(shown)):
                #expect(sameBytes(pack.arabic, shown.arabic))
                #expect(sameBytes(pack.ref, shown.reference))
                #expect(sameBytes(pack.english, shown.english))
                #expect(pack.translit == shown.transliteration)
                checked += 1
            default:
                break
            }
        }
        #expect(checked > 0)
    }

    @Test("G1-45 list, table, steps and school-comparison strings reach the component unchanged")
    func structuredBlocks() throws {
        let store = try PackFixture.store()
        var checked = 0
        for block in blocks(store) {
            switch (block, BlockPresentation(block)) {
            case let (.list(pack), .list(_, items, _)):
                #expect(pack.items == items)
                checked += 1
            case let (.table(pack), .table(shown)):
                #expect(pack.columns == shown.columns && pack.rows == shown.rows)
                #expect(pack.title == shown.title && pack.note == shown.note)
                checked += 1
            case let (.steps(pack), .steps(_, steps)):
                #expect(pack.steps.map(\.title) == steps.map(\.title))
                #expect(pack.steps.map(\.body) == steps.map(\.text))
                #expect(pack.steps.map(\.number) == steps.map(\.number))
                checked += 1
            case let (.schoolDiff(pack), .schoolDiff(_, _, rows)):
                #expect(pack.rows.map(\.text) == rows.map(\.text))
                #expect(pack.rows.map(\.schools.count) == rows.map(\.schools.count))
                checked += 1
            case let (.terms(pack), .terms(_, items, _)):
                #expect(pack.items.map(\.term) == items.map(\.term))
                #expect(pack.items.map(\.arabic) == items.map(\.arabic))
                checked += 1
            case let (.link(pack), .link(label, _)):
                #expect(sameBytes(pack.label, label))
                checked += 1
            default:
                break
            }
        }
        #expect(checked > 0)
    }

    @Test("G1-45 a school comparison keeps the pack's title and topic apart; no title means no heading")
    func schoolDiffHeading() throws {
        let store = try PackFixture.store()
        var untitled = 0
        for case let .schoolDiff(pack) in blocks(store) {
            guard case let .schoolDiff(heading, topic, _) = BlockPresentation(.schoolDiff(pack)) else {
                Issue.record("not a school comparison")
                continue
            }
            #expect(heading == pack.title)
            #expect(topic == pack.topic)
            if pack.title == nil { untitled += 1 }
        }
        #expect(untitled > 0, "the pack has comparisons without a title; the heading must be left out for them")
    }

    @Test("G1-45 the lesson header, key points, reflect and word chips are the pack's strings")
    func lessonLevelStrings() throws {
        let store = try PackFixture.store()
        for lesson in store.lessons {
            let context = LessonContext(store: store, lesson: lesson)
            for (shown, chip) in zip(context.words, lesson.wordChips ?? []) {
                if chip.label.contains(" · ") {
                    #expect("\(shown.transliteration) · \(shown.meaning)" == chip.label, "\(lesson.id)")
                } else {
                    // A label with no meaning is shown whole, as the word's name.
                    #expect(shown.transliteration == chip.label && shown.meaning.isEmpty, "\(lesson.id)")
                }
            }
            #expect(context.words.count == (lesson.wordChips ?? []).count)
            let stage = try #require(store.stage(forLesson: lesson))
            #expect(context.stageTitle == stage.title)
            #expect(context.stageNumber == stage.num)
            #expect(context.lessonCount == stage.lessonIds.count)
            #expect(stage.lessonIds[context.lessonNumber - 1] == lesson.id)
        }
    }

    @Test("G1-45 next, previous and check-in wiring follows the pack")
    func navigationTargets() throws {
        let store = try PackFixture.store()
        for lesson in store.lessons {
            let context = LessonContext(store: store, lesson: lesson)
            if lesson.checkInId != nil {
                #expect(context.destination == .checkIn, "\(lesson.id)")
            } else if let next = lesson.next?.lessonId, let target = store.lesson(id: next) {
                #expect(context.destination == .next(title: target.title), "\(lesson.id)")
            }
            if context.lessonNumber > 1, let stage = store.stage(forLesson: lesson),
               let previous = store.lesson(id: stage.lessonIds[context.lessonNumber - 2]) {
                #expect(context.previousTitle == previous.title)
            } else if context.lessonNumber == 1 {
                #expect(context.previousTitle == nil)
            }
        }
    }

    @Test("G1-45 every link destination in the pack parses to a typed target, none is dropped")
    func links() throws {
        let store = try PackFixture.store()
        var count = 0
        for case let .link(pack) in blocks(store) {
            let link = LessonLink(pack.destination)
            if case .unknown = link { Issue.record("unrecognised link destination \(pack.destination)") }
            #expect(link.rawValue == pack.destination)
            count += 1
        }
        #expect(count > 0)
    }
}
