import UsoolContent
import UsoolUI

/// What a block hands to its `UsoolUI` component: plain values, no views. The one exhaustive mapping from the
/// pack's `Block` to a component lives in `init(_:)` below; a switch with no `default`, so a new block type does
/// not compile until it has a case here and a view in `LessonBlockView`.
///
/// Every string is the pack's string, untouched. Keeping this step free of views is what lets a test check that.
enum BlockPresentation: Equatable {
    struct Step: Equatable {
        let number: Int
        let title: String
        let count: String?
        let level: StepLevel?
        let text: String
        let phrases: [Phrase]
        let notes: [String]
    }

    struct Phrase: Equatable {
        let title: String?
        let arabic: String
        let transliteration: String
        let english: String
        let source: String?
    }

    struct Quran: Equatable {
        let title: String?
        let subtitle: String?
        let intro: String?
        let reference: String
        let arabic: String
        let transliteration: String?
        let english: String
    }

    struct Table: Equatable {
        let title: String?
        let columns: [String]
        let rows: [[String]]
        let note: String?
    }

    struct Term: Equatable {
        let term: String
        let arabic: String?
        let gloss: String?
        let text: String?
    }

    case heading(text: String, level: SectionHeading.Level, kicker: String?)
    case prose(text: String)
    case list(title: String?, items: [String], style: ChecklistCard.Style)
    case phrase(title: String?, arabic: String, transliteration: String, english: String, source: String?)
    case quran(Quran)
    case quote(text: String, reference: String)
    case steps(title: String?, steps: [Step])
    case checklist(title: String, items: [String])
    case table(Table)
    case schoolDiff(heading: String, topic: String, rows: [UsoolUI.SchoolDiffRow])
    case callout(title: String?, text: String, tone: Callout.Tone)
    case recipients(title: String?, items: [String])
    case link(label: String, destination: LessonLink)
    case terms(title: String?, items: [Term], numbered: Bool)
    /// Block types whose component belongs to a later template (G1-48). They never occur in an `article` or a
    /// `guide`, and draw nothing until their component exists.
    case deferred(BlockType)

    /// The types `.deferred` stands for. A test pins this list, so growing it is a decision, not an accident.
    static let deferredTypes: Set<BlockType> = [.imams, .nisab, .zakatCalculator]

    var isDeferred: Bool {
        if case .deferred = self { return true }
        return false
    }

    init(_ block: Block) {
        self = block.presentation
    }

    fileprivate static func school(_ id: SchoolId) -> TagSchool {
        switch id {
        case .hanafi: .hanafi
        case .maliki: .maliki
        case .shafii: .shafii
        case .hanbali: .hanbali
        }
    }
}

extension Block {
    /// The one exhaustive mapping from a pack block to what its component needs. No `default`.
    var presentation: BlockPresentation {
        switch self {
        case .heading(let heading):
            return BlockPresentation.heading(
                text: heading.text, level: heading.level <= 2 ? .section : .subsection, kicker: heading.kicker
            )
        case .paragraph(let paragraph):
            return .prose(text: paragraph.text)
        case .list(let list):
            return .list(title: list.title, items: list.items, style: list.style == .numbered ? .numbered : .bullets)
        case .phrase(let phrase):
            return .phrase(
                title: phrase.title, arabic: phrase.arabic, transliteration: phrase.translit,
                english: phrase.english, source: phrase.source
            )
        case .quran(let quran):
            return .quran(BlockPresentation.Quran(
                title: quran.title, subtitle: quran.subtitle, intro: quran.intro, reference: quran.ref,
                arabic: quran.arabic, transliteration: quran.translit, english: quran.english
            ))
        case .quote(let quote):
            return .quote(text: quote.text, reference: quote.ref)
        case .steps(let steps):
            return .steps(title: steps.title, steps: steps.steps.map(BlockPresentation.Step.init))
        case .checklist(let checklist):
            return .checklist(title: checklist.title, items: checklist.items)
        case .table(let table):
            return .table(BlockPresentation.Table(
                title: table.title, columns: table.columns, rows: table.rows, note: table.note
            ))
        case .schoolDiff(let diff):
            // The card needs a heading; the pack's `title` when it has one, otherwise the topic stands in.
            let rows = diff.rows.map { row in
                UsoolUI.SchoolDiffRow(schools: row.schools.map(BlockPresentation.school), text: row.text)
            }
            return .schoolDiff(
                heading: diff.title ?? diff.topic, topic: diff.title == nil ? "" : diff.topic, rows: rows
            )
        case .callout(let callout):
            return .callout(title: callout.title, text: callout.text, tone: callout.tone == .aid ? .aid : .note)
        case .recipients(let recipients):
            return .recipients(title: recipients.title, items: recipients.items)
        case .link(let link):
            return .link(label: link.label, destination: LessonLink(link.destination))
        case .terms(let terms):
            return .terms(
                title: terms.title,
                items: terms.items.map {
                    BlockPresentation.Term(term: $0.term, arabic: $0.arabic, gloss: $0.gloss, text: $0.text)
                },
                numbered: terms.numbered
            )
        case .imams: return .deferred(.imams)
        case .nisab: return .deferred(.nisab)
        case .zakatCalculator: return .deferred(.zakatCalculator)
        }
    }
}

extension BlockPresentation.Step {
    init(_ step: UsoolContent.Step) {
        number = step.number
        title = step.title
        count = step.count
        level = step.tag.map { $0 == .essential ? StepLevel.essential : StepLevel.recommended }
        text = step.body
        phrases = ([step.phrase].compactMap { $0 } + (step.phrases ?? [])).map {
            BlockPresentation.Phrase(
                title: $0.title, arabic: $0.arabic, transliteration: $0.translit, english: $0.english,
                source: $0.source
            )
        }
        notes = ([step.note].compactMap { $0 } + (step.notes ?? []))
    }
}
