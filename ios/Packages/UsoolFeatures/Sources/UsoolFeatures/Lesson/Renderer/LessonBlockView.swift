import SwiftUI
import UsoolContent
import UsoolUI

/// One block of a lesson, drawn by the `UsoolUI` component for its type. Exhaustive over `BlockPresentation`,
/// itself exhaustive over the schema's block types, so a new type has to be given a view before this compiles.
///
/// `imams` is the pack's list of imams, for the `imams` block. `live` draws the blocks that need live data; it is
/// never asked about any other block.
struct LessonBlockView<Live: View>: View {
    let presentation: BlockPresentation
    let settings: LessonRenderSettings
    let treatment: BlockTreatment
    let imams: [Imam]
    let openLink: (LessonLink) -> Void
    let live: (LessonLiveContent) -> Live

    init(
        _ presentation: BlockPresentation,
        settings: LessonRenderSettings,
        treatment: BlockTreatment = .standard,
        imams: [Imam] = [],
        openLink: @escaping (LessonLink) -> Void = { _ in },
        @ViewBuilder live: @escaping (LessonLiveContent) -> Live
    ) {
        self.presentation = presentation
        self.settings = settings
        self.treatment = treatment
        self.imams = imams
        self.openLink = openLink
        self.live = live
    }

    var body: some View {
        switch presentation {
        case let .heading(text, level, kicker):
            SectionHeading(text, level: level, kicker: kicker)
        case let .prose(text):
            RichText(text)
        case let .list(title, items, style):
            ChecklistCard(title: title, items: items, style: style)
        case let .phrase(title, arabic, transliteration, english, source):
            titled(title) {
                PhraseBlock(
                    arabic: arabic, transliteration: transliteration, english: english, source: source,
                    showArabic: settings.showArabic
                )
            }
        case let .quran(quran):
            titled(quran.title) {
                if let subtitle = quran.subtitle { RichText(subtitle, style: .bodyS) }
                if let intro = quran.intro { RichText(intro) }
                QuranBlock(
                    reference: quran.reference, arabic: quran.arabic, transliteration: quran.transliteration,
                    english: quran.english, showArabic: settings.showArabic
                )
            }
        case let .quote(text, reference):
            QuoteBlock(text: text, reference: reference)
        case let .steps(title, steps):
            titled(title) {
                ForEach(steps, id: \.number) { stepView($0) }
            }
        case let .checklist(title, items):
            ChecklistCard(title: title, items: items)
        case let .table(table):
            titled(table.title) {
                if treatment == .prayer, let structure = table.structure {
                    PrayerStructureTable(columns: structure.columns, rows: structure.rows, note: table.note)
                } else {
                    DataTable(columns: table.columns, rows: table.rows)
                    if let note = table.note { Callout(note) }
                }
            }
        case let .schoolDiff(heading, topic, rows):
            SchoolDiffCard(heading: heading, topic: topic, rows: rows, userSchool: settings.userSchool)
        case let .callout(title, text, tone):
            // A titled callout is the story box, its title a kicker inside it (`Lesson.dc.html`, H-64 (b)).
            Callout(text, tone: tone, title: title)
        case let .recipients(title, items):
            recipients(title: title, items: items)
        case let .link(label, destination):
            LessonLinkRow(label: label) { openLink(destination) }
        case let .terms(title, items, numbered):
            LessonTerms(title: title, items: items, numbered: numbered)
        case .imams:
            ForEach(imams.indices, id: \.self) { imamCard(imams[$0]) }
        case let .live(type):
            if let kind = LessonLiveContent(blockType: type) { live(kind) }
        }
    }

    private func titled(_ title: String?, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            if let title { SectionHeading(title, level: .subsection) }
            content()
        }
    }

    private func imamCard(_ imam: Imam) -> some View {
        ImamCard(
            school: BlockPresentation.school(imam.school), arabicName: imam.arabic, name: imam.name,
            dates: imam.dates, text: imam.text
        )
    }

    /// The grid has a title; the pack's title is optional, so a list without one keeps the plain list it had.
    @ViewBuilder private func recipients(title: String?, items: [String]) -> some View {
        if let title {
            RecipientGrid(title: title, items: items)
        } else {
            ChecklistCard(title: nil, items: items)
        }
    }

    /// The rule that decides which component draws a step: a `PrayerStep` in the prayer treatment when the step has a
    /// posture and a label, a `StepCard` otherwise. The tests count the pack's steps through this rule.
    static func drawsPrayerStep(_ step: BlockPresentation.Step, treatment: BlockTreatment) -> Bool {
        treatment == .prayer && step.posture != nil && step.label != nil
    }

    @ViewBuilder private func stepView(_ step: BlockPresentation.Step) -> some View {
        if Self.drawsPrayerStep(step, treatment: treatment), let posture = step.posture, let label = step.label {
            prayerStep(step, posture: posture, label: label)
        } else {
            plainStep(step)
        }
    }

    /// A step with a posture and a finished label: the label, figure, instruction, phrases and the first note.
    private func prayerStep(_ step: BlockPresentation.Step, posture: PrayerPosture, label: String) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            PrayerStep(
                label: label, posture: posture, title: step.title, text: step.text,
                phrases: step.phrases.map {
                    PrayerStep.Phrase(arabic: $0.arabic, transliteration: $0.transliteration, english: $0.english)
                },
                note: step.notes.first, showArabic: settings.showArabic
            )
            ForEach(Array(step.notes.dropFirst().enumerated()), id: \.offset) { Callout($0.element) }
        }
    }

    private func plainStep(_ step: BlockPresentation.Step) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            StepCard(number: step.number, title: step.title, count: step.count, level: step.level, text: step.text)
            ForEach(step.phrases.indices, id: \.self) { index in
                let phrase = step.phrases[index]
                PhraseBlock(
                    arabic: phrase.arabic, transliteration: phrase.transliteration, english: phrase.english,
                    source: phrase.source, showArabic: settings.showArabic
                )
            }
            ForEach(step.notes.indices, id: \.self) { Callout(step.notes[$0]) }
        }
    }
}

extension LessonBlockView where Live == EmptyView {
    /// A block with no live-content slot: live blocks draw nothing.
    init(
        _ presentation: BlockPresentation,
        settings: LessonRenderSettings,
        treatment: BlockTreatment = .standard,
        imams: [Imam] = [],
        openLink: @escaping (LessonLink) -> Void = { _ in }
    ) {
        self.init(
            presentation, settings: settings, treatment: treatment, imams: imams, openLink: openLink,
            live: { _ in EmptyView() }
        )
    }
}

/// How a template wants shared blocks drawn. Only the prayer template differs: its steps carry a posture and its
/// four-column table is the prayer structure table. Everything else draws the same everywhere.
enum BlockTreatment: Equatable {
    case standard
    case prayer
}
