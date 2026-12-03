import SwiftUI
import UsoolUI

/// One block of a lesson, drawn by the `UsoolUI` component for its type. Exhaustive over `BlockPresentation`,
/// itself exhaustive over the schema's block types, so a new type has to be given a view before this compiles.
struct LessonBlockView: View {
    let presentation: BlockPresentation
    let settings: LessonRenderSettings
    let openLink: (LessonLink) -> Void

    init(
        _ presentation: BlockPresentation,
        settings: LessonRenderSettings,
        openLink: @escaping (LessonLink) -> Void = { _ in }
    ) {
        self.presentation = presentation
        self.settings = settings
        self.openLink = openLink
    }

    var body: some View {
        switch presentation {
        case let .heading(text, level, kicker):
            SectionHeading(text, level: level, kicker: kicker)
        case let .prose(text):
            LessonProse(text)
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
                if let subtitle = quran.subtitle { LessonProse(subtitle, style: .bodyS) }
                if let intro = quran.intro { LessonProse(intro) }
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
                DataTable(columns: table.columns, rows: table.rows)
                if let note = table.note { Callout(note) }
            }
        case let .schoolDiff(heading, topic, rows):
            SchoolDiffCard(heading: heading, topic: topic, rows: rows, userSchool: settings.userSchool)
        case let .callout(title, text, tone):
            titled(title) { Callout(text, tone: tone) }
        case let .recipients(title, items):
            ChecklistCard(title: title, items: items)
        case let .link(label, destination):
            LessonLinkRow(label: label) { openLink(destination) }
        case let .terms(title, items, numbered):
            LessonTerms(title: title, items: items, numbered: numbered)
        case .deferred:
            // Imams, Nisab and the zakat calculator belong to the G1-48 templates; nothing to draw yet.
            EmptyView()
        }
    }

    private func titled(_ title: String?, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            if let title { SectionHeading(title, level: .subsection) }
            content()
        }
    }

    private func stepView(_ step: BlockPresentation.Step) -> some View {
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
