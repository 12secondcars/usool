import SwiftUI
import UsoolDesign

/// One Arabic term from the Words list: its transliteration and English ("Shahadah · The testimony of faith"), the
/// Arabic, and the definition. Values in, nothing fetched; every string is passed in from the content.
///
/// `isHighlighted` is the state a lesson's word link lands on: the card is tinted green and its border is 2 pt, not
/// 1 pt, so colour is not the only signal, and VoiceOver hears "selected" (the `isSelected` trait), which is what a
/// row the user was taken to is in a list. The screen scrolls to the card; this view only draws the state.
///
/// Layout: the title and the Arabic share a baseline, the Arabic at the trailing end, as in the prototype. From the
/// accessibility text sizes the Arabic goes on its own line under the title, because the title needs the width.
///
/// VoiceOver reads one element in this order: the transliteration and English ("Shahadah, The testimony of faith"),
/// the Arabic in the Arabic voice, then the definition. `PhraseBlock` reads Arabic first because there the reader is
/// about to say the Arabic aloud and needs it before its transliteration; here the entry is a glossary term, so the
/// term the user knows (in English letters) names the entry, the Arabic is the term itself, and the definition
/// explains it, in that order. What VoiceOver says is expected, to be confirmed on a device (H-37).
public struct WordCard: View {
    private let transliteration: String
    private let english: String
    private let arabic: String
    private let definition: String
    private let isHighlighted: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - transliteration: the word in Latin letters ("Shahadah"), from the content.
    ///   - english: what it means in English ("The testimony of faith"), from the content.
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

    static var borderWidth: CGFloat { 1 }
    static var highlightedBorderWidth: CGFloat { 2 }
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }

    /// The Arabic goes under the title from the accessibility sizes.
    static func stacksArabic(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    /// "Shahadah, The testimony of faith": the title as VoiceOver reads it (no middle dot).
    func spokenTitle(locale: Locale) -> String {
        UsoolCatalog.string("WordCard.spokenTitle", defaultValue: "\(transliteration), \(english)", locale: locale)
    }

    private var title: some View {
        TwoStyleTitle(
            first: .init(
                text: transliteration + " ", style: .bodyL, weight: .extrabold, color: UsoolColor.Text.primary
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

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            titleAndArabic
            UsoolText(verbatim: definition, style: .caption, color: UsoolColor.Text.secondary)
        }
        .padding(.horizontal, UsoolSpace.scale[7])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(isHighlighted ? UsoolColor.Surface.greenTint : UsoolColor.Surface.card))
        .overlay(
            shape.strokeBorder(
                isHighlighted ? UsoolColor.Green.s700 : UsoolColor.Border.default,
                lineWidth: isHighlighted ? Self.highlightedBorderWidth : Self.borderWidth
            )
        )
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
    }
}

#if DEBUG
private func wordPreview(_ word: PreviewWord, isHighlighted: Bool = false) -> some View {
    WordCard(
        transliteration: word.transliteration, english: word.english, arabic: word.arabic,
        definition: word.definition, isHighlighted: isHighlighted
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Short") { wordPreview(PreviewSamples.secondWord) }

#Preview("Long definition") { wordPreview(PreviewSamples.longestDefinitionWord) }

#Preview("Longest transliteration") { wordPreview(PreviewSamples.longestTransliterationWord) }

#Preview("Highlighted") { wordPreview(PreviewSamples.firstWord, isHighlighted: true) }

#Preview("AX3") { ScrollView { wordPreview(PreviewSamples.firstWord) }.dynamicTypeSize(.accessibility3) }

#Preview("AX5, highlighted") {
    ScrollView { wordPreview(PreviewSamples.longestTransliterationWord, isHighlighted: true) }
        .dynamicTypeSize(.accessibility5)
}
#endif
