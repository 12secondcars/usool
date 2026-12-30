#if DEBUG
import SwiftUI
import UsoolDesign

struct WordSetHeaderCatalogPage: View {
    var body: some View {
        WordSetHeader(
            name: PreviewSamples.wordSetName, dimension: PreviewSamples.wordSetDimension,
            count: PreviewSamples.wordSetCount
        )
        WordSetHeader(name: PreviewSamples.wordSetName, dimension: PreviewSamples.wordSetDimension, count: 1)
    }
}

struct WordCardCatalogPage: View {
    private func card(_ word: PreviewWord, isHighlighted: Bool = false) -> some View {
        WordCard(
            transliteration: word.transliteration, english: word.english, arabic: word.arabic,
            definition: word.definition, isHighlighted: isHighlighted
        )
    }

    var body: some View {
        BorderedList(inset: BorderedListInset.wordsAndNames) {
            card(PreviewSamples.secondWord)
            card(PreviewSamples.longestDefinitionWord)
            card(PreviewSamples.firstWord, isHighlighted: true)
        }
    }
}

/// Catalog state: the screen would open the list of the 99 Names; here a tap only has to be possible.
struct NamesEntryCardCatalogPage: View {
    var body: some View {
        NamesEntryCard(
            arabic: PreviewSamples.namesEntryArabic, title: PreviewSamples.namesEntryTitle,
            caption: PreviewSamples.namesEntryCaption, onOpen: {}
        )
    }
}

struct NameCardCatalogPage: View {
    private func card(_ name: PreviewName) -> some View {
        NameCard(
            number: name.number, transliteration: name.transliteration, arabic: name.arabic, english: name.english,
            meaning: name.meaning
        )
    }

    var body: some View {
        BorderedList(inset: BorderedListInset.wordsAndNames) {
            card(PreviewSamples.firstName)
            card(PreviewSamples.lastName)
            card(PreviewSamples.longestTransliterationName)
        }
    }
}
#endif
