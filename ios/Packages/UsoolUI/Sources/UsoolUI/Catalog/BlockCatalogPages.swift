#if DEBUG
import SwiftUI
import UsoolDesign

struct PhraseBlockCatalogPage: View {
    var body: some View {
        PhraseBlock(
            arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
            english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource
        )
        PhraseBlock(
            arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
            english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource, showArabic: false
        )
        PhraseBlock(
            arabic: PreviewSamples.takbir, transliteration: PreviewSamples.takbirTransliteration,
            english: PreviewSamples.takbirEnglish, arabicStyle: .quran
        )
    }
}

struct QuranBlockCatalogPage: View {
    var body: some View {
        QuranBlock(
            reference: PreviewSamples.ikhlasHeading, arabic: PreviewSamples.ikhlasArabic,
            transliteration: PreviewSamples.ikhlasTransliteration, english: PreviewSamples.ikhlasEnglish
        )
        QuranBlock(
            reference: PreviewSamples.ikhlasHeading, arabic: PreviewSamples.ikhlasArabic,
            transliteration: PreviewSamples.ikhlasTransliteration, english: PreviewSamples.ikhlasEnglish,
            showArabic: false
        )
    }
}

struct QuoteBlockCatalogPage: View {
    var body: some View {
        QuoteBlock(text: PreviewSamples.quoteText, reference: PreviewSamples.quoteReference)
    }
}

struct StepCardCatalogPage: View {
    var body: some View {
        StepCard(number: 1, title: "Step title", count: "Once", level: .essential, text: "What to do in this step.")
        StepCard(
            number: 2, title: "Step title", count: "3 times", level: .recommended, text: "What to do in this step."
        )
        StepCard(number: 3, title: "A compact step", text: "What to do in this step, in a sentence or two.")
    }
}

struct ChecklistCardCatalogPage: View {
    var body: some View {
        ChecklistCard(title: "Before you start", items: ["First item.", "Second item with a **bold** word."])
        ChecklistCard(
            items: ["First item.", "Second item.", "Third item."], style: .numbered, note: "A closing note."
        )
    }
}

struct CalloutCatalogPage: View {
    var body: some View {
        Callout("A short remark that sits inside a lesson.")
        Callout("This is a learning aid, not a ruling. **Ask a teacher.**", tone: .aid)
        Callout("This is a learning aid, not a ruling.", tone: .aid, action: {})
        Callout("A short story that opens a lesson, in the body size.", title: "The story")
    }
}

struct KeyPointsCatalogPage: View {
    var body: some View {
        KeyPoints(["The first point in a sentence.", "A second point.", "A third point."])
    }
}

struct WordLinksCatalogPage: View {
    @State private var chosen = ""

    var body: some View {
        WordLinks(words: WordLinks.Word.samples, onSelect: { chosen = $0 })
        UsoolText(verbatim: "Chosen: \(chosen)", style: .bodyS)
            .accessibilityIdentifier("wordLinksChosen")
    }
}

struct NextLessonButtonCatalogPage: View {
    var body: some View {
        NextLessonButton(.next(title: "Ghusl, the ritual bath"), onContinue: {})
        NextLessonButton(.checkIn, onContinue: {})
        NextLessonButton(.endOfPath, previousTitle: "Family, kin and neighbors", onContinue: {}, onPrevious: {})
    }
}

struct SectionHeadingCatalogPage: View {
    var body: some View {
        SectionHeading("A section heading")
        SectionHeading("A sub-section heading", level: .subsection)
        SectionHeading("With a kicker", kicker: "The essentials")
    }
}
#endif
