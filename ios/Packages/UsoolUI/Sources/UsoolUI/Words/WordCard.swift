import SwiftUI
import UsoolDesign

/// One Arabic term from the Words list: its transliteration and English (`PreviewSamples.firstWord`, joined by a
/// middle dot), the Arabic, and the definition. Values in, nothing fetched; every string is passed in from the content.
///
/// It is a row, not a card: the prototype lists the words as rows of one bordered container with a hairline between
/// them, so this draws the row only, with its own 12 pt above and below, no border, radius or fill, and
/// `BorderedList` draws the container and the hairlines. The Words screen's list is eager (the default stack), so the
/// screen passes the rows to it and puts it in its scroll view; the row needs no lazy stack of its own.
///
/// `isHighlighted` is the state a lesson's word link lands on: the row is tinted green across the list and has a 2 pt
/// border inside it (the list draws the border, so it follows the list's rounded corners where the row is first or
/// last; a row outside a list draws its own), so colour is not the only
/// signal. It does not carry the `isSelected` trait: the highlight is brief, and "selected" would tell a VoiceOver
/// user the list is selectable. G3 moves accessibility focus to the row when a word link lands. The screen scrolls to
/// the row; this view only draws the state.
///
/// Layout: the title and the Arabic share a baseline, the Arabic at the trailing end, as in the prototype. From the
/// accessibility text sizes the Arabic goes on its own line under the title, because the title needs the width.
///
/// VoiceOver reads one element in this order: the transliteration and English (a comma between them, as in
/// `PreviewSamples.firstWord`), the Arabic in the Arabic voice, then the definition. `PhraseBlock` reads Arabic first
/// because there the reader is about to say the Arabic aloud and needs it before its transliteration; here the entry
/// is a glossary term, so the term the user knows (in English letters) names the entry, the Arabic is the term itself,
/// and the definition explains it, in that order. What VoiceOver says is expected, to be confirmed on a device (H-37).
public struct WordCard: View {
    private let transliteration: String
    private let english: String
    private let arabic: String
    private let definition: String
    private let isHighlighted: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.borderedListInset) private var listInset
    @Environment(\.isInBorderedList) private var isInList

    /// - Parameters:
    ///   - transliteration: the word in Latin letters, from the content.
    ///   - english: what it means in English, from the content.
    ///   - arabic: the word in Arabic script, from the content. Passed to `ArabicText` untouched.
    ///   - definition: the definition, from the content.
    ///   - isHighlighted: true when a word link took the user to this card.
    public init(
        transliteration: String, english: String, arabic: String, definition: String, isHighlighted: Bool = false
    ) {
        self.transliteration = transliteration
        self.english = english
        self.arabic = arabic
        self.definition = definition
        self.isHighlighted = isHighlighted
    }

    /// The space between the transliteration and the middle dot is a no-break space, so the dot never starts a line.
    static var dotJoin: String { "\u{00A0}" }

    /// The row's own 12 pt above and below; the list adds none.
    static var verticalPadding: CGFloat { UsoolSpace.scale[6] }
    static var highlightedBorderWidth: CGFloat { BorderedListHighlight.borderWidth }

    /// The Arabic goes under the title from the accessibility sizes.
    static func stacksArabic(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    /// The transliteration, a comma and the English: the title as VoiceOver reads it (no middle dot).
    func spokenTitle(locale: Locale) -> String {
        UsoolCatalog.string("WordCard.spokenTitle", defaultValue: "\(transliteration), \(english)", locale: locale)
    }

    private var title: some View {
        TwoStyleTitle(
            first: .init(
                text: transliteration + Self.dotJoin, style: .bodyL, weight: .extrabold, color: UsoolColor.Text.primary
            ),
            second: .init(text: "· " + english, style: .bodyXS, weight: .bold, color: UsoolColor.Green.s700)
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityLabel(Text(verbatim: spokenTitle(locale: locale)))
    }

    private var arabicText: some View {
        ArabicText(arabic, style: .s, color: UsoolColor.Green.s700)
    }

    @ViewBuilder private var titleAndArabic: some View {
        if Self.stacksArabic(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                title
                arabicText
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: UsoolSpace.scale[5]) {
                title
                // The Arabic keeps its own width on one line; the title wraps in what is left.
                arabicText.fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    /// The tint of a highlighted row, reaching the list's edges over its inset. The list clips it to its rounded shape.
    private var highlight: some View {
        Rectangle().fill(UsoolColor.Surface.greenTint).padding(.horizontal, -listInset)
    }

    /// The 2 pt border of a highlighted row that is not in a list. In a list the row says it is highlighted (a
    /// container value) and the list draws the border, so it follows the list's rounded corners.
    private var highlightBorder: some View {
        Rectangle()
            .strokeBorder(UsoolColor.Green.s700, lineWidth: Self.highlightedBorderWidth)
            .padding(.horizontal, -listInset)
    }

    /// The title, the Arabic and the definition, without the row's own padding.
    var rowContent: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            titleAndArabic
            UsoolText(verbatim: definition, style: .caption, color: UsoolColor.Text.secondary, lineHeight: .declared)
        }
    }

    public var body: some View {
        rowContent
            .padding(.vertical, Self.verticalPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { if isHighlighted { highlight } }
            .overlay { if isHighlighted, !isInList { highlightBorder } }
            .containerValue(\.borderedListHighlighted, isHighlighted)
            .accessibilityElement(children: .combine)
    }
}

#if DEBUG
@MainActor private func wordRow(_ word: PreviewWord, isHighlighted: Bool = false) -> WordCard {
    WordCard(
        transliteration: word.transliteration, english: word.english, arabic: word.arabic,
        definition: word.definition, isHighlighted: isHighlighted
    )
}

@MainActor private func wordPreview(_ word: PreviewWord, isHighlighted: Bool = false) -> some View {
    BorderedList(inset: BorderedListInset.wordsAndNames) { wordRow(word, isHighlighted: isHighlighted) }
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Surface.canvas)
}

#Preview("Short") { wordPreview(PreviewSamples.secondWord) }

#Preview("Long definition") { wordPreview(PreviewSamples.longestDefinitionWord) }

#Preview("Longest transliteration") { wordPreview(PreviewSamples.longestTransliterationWord) }

#Preview("Highlighted") { wordPreview(PreviewSamples.firstWord, isHighlighted: true) }

#Preview("Three in a list, the second highlighted") {
    BorderedList(inset: BorderedListInset.wordsAndNames) {
        wordRow(PreviewSamples.secondWord)
        wordRow(PreviewSamples.firstWord, isHighlighted: true)
        wordRow(PreviewSamples.longestTransliterationWord)
    }
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") { ScrollView { wordPreview(PreviewSamples.firstWord) }.dynamicTypeSize(.accessibility3) }

#Preview("AX5, highlighted") {
    ScrollView { wordPreview(PreviewSamples.longestTransliterationWord, isHighlighted: true) }
        .dynamicTypeSize(.accessibility5)
}
#endif
