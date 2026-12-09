import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("QuranBlock")
struct QuranBlockTests {
    private var fourVerses: QuranBlock {
        QuranBlock(
            reference: PreviewSamples.ikhlasHeading, arabic: PreviewSamples.ikhlasArabic,
            transliteration: PreviewSamples.ikhlasTransliteration, english: PreviewSamples.ikhlasEnglish
        )
    }

    private func sevenVerses(showArabic: Bool = true) -> QuranBlock {
        QuranBlock(
            reference: "Al-Fatihah", arabic: PreviewSamples.longVerses,
            transliteration: PreviewSamples.fatihahTransliteration, english: PreviewSamples.fatihahEnglish,
            showArabic: showArabic
        )
    }

    @Test func fourVersesAtDefaultAndAX3() {
        assertSnapshot(of: fourVerses.padding(20), name: "quranblock_four_verses")
    }

    @Test func sevenVersesWithSeparatorsAtDefault() {
        assertSnapshot(of: sevenVerses().padding(20), name: "quranblock_seven_verses", sizes: [.standard])
    }

    /// Seven verses with a line-per-verse transliteration and English at AX3 or AX5 is taller than a snapshot
    /// image can be, so the largest sizes are covered with the four-verse chapter.
    @Test func multiVerseWrapsWithoutClippingAtAX5() {
        assertSnapshot(of: fourVerses.padding(20), name: "quranblock_four_verses", sizes: [.ax5])
    }

    @Test func arabicHiddenShowsTheRevealLink() {
        assertSnapshot(
            of: sevenVerses(showArabic: false).padding(20), name: "quranblock_hidden", sizes: [.standard, .ax3]
        )
    }

    @Test func withoutTransliterationAtDefault() {
        let block = QuranBlock(
            reference: PreviewSamples.ikhlasHeading, arabic: PreviewSamples.ikhlasArabic,
            english: PreviewSamples.ikhlasEnglish
        )
        assertSnapshot(of: block.padding(20), name: "quranblock_no_translit", sizes: [.standard])
    }

    @Test("A11Y-4 reading order is Arabic, transliteration, English, reference")
    func partsFollowTheReadingOrder() {
        #expect(fourVerses.parts == [.arabic, .transliteration, .english, .reference])
    }

    @Test func partsSkipTheTransliterationWhenThereIsNone() {
        let block = QuranBlock(reference: "Ref", arabic: "a", english: "e")
        #expect(block.parts == [.arabic, .english, .reference])
    }

    @Test("QA 4.4 Show Arabic off hides the Arabic and shows the reveal link, as PhraseBlock does")
    func hiddenBehavesLikePhraseBlock() {
        let hidden = sevenVerses(showArabic: false)
        #expect(!hidden.isArabicVisible)
        #expect(hidden.parts == [.revealLink, .transliteration, .english, .reference])
        #expect(sevenVerses().isArabicVisible)
    }

    @Test func revealedShowsTheArabicInPlace() {
        let revealed = QuranBlock(
            reference: "Ref", arabic: "a", english: "e", showArabic: false, startsRevealed: true
        )
        #expect(revealed.isArabicVisible)
        #expect(revealed.parts == [.arabic, .english, .reference])
    }

    @Test("CT-4 the Arabic reaches the screen untouched, verse separators included")
    func theArabicIsNeverEdited() {
        #expect(PreviewSamples.longVerses.unicodeScalars.contains("\u{06DD}"))
        let attributed = ArabicText.attributed(PreviewSamples.longVerses)
        #expect(String(attributed.characters) == PreviewSamples.longVerses)
    }
}
