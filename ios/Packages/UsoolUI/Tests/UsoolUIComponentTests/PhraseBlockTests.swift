import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PhraseBlock")
struct PhraseBlockTests {
    private func block(
        showArabic: Bool = true, startsRevealed: Bool = false, source: String? = PreviewSamples.duaSource
    ) -> PhraseBlock {
        PhraseBlock(
            arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
            english: PreviewSamples.duaEnglish, source: source,
            showArabic: showArabic, startsRevealed: startsRevealed
        )
    }

    @Test func shownAtDefaultAndAX3() {
        assertSnapshot(of: block().padding(20), name: "phraseblock_shown")
    }

    @Test func hiddenShowsTheRevealLinkAtDefaultAndAX3() {
        assertSnapshot(of: block(showArabic: false).padding(20), name: "phraseblock_hidden")
    }

    @Test func revealedAtDefaultAndAX3() {
        assertSnapshot(of: block(showArabic: false, startsRevealed: true).padding(20), name: "phraseblock_revealed")
    }

    @Test func noClippingAtAX5OnTheSmallPhone() {
        assertSnapshot(
            of: block().padding(20), name: "phraseblock_shown", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: block(showArabic: false).padding(20), name: "phraseblock_hidden", sizes: [.ax5]
        )
    }

    @Test func shortPhraseWithoutASourceLine() {
        let short = PhraseBlock(
            arabic: PreviewSamples.takbir, transliteration: PreviewSamples.takbirTransliteration,
            english: PreviewSamples.takbirEnglish, arabicStyle: .quran
        )
        assertSnapshot(of: short.padding(20), name: "phraseblock_short", sizes: [.standard])
    }

    @Test("A11Y-3 VoiceOver order is Arabic, transliteration, English, source")
    func partsFollowTheReadingOrder() {
        #expect(block().parts == [.arabic, .transliteration, .english, .source])
        #expect(block(source: nil).parts == [.arabic, .transliteration, .english])
    }

    @Test("QA 4.4 Show Arabic off hides the Arabic and shows the reveal link")
    func hiddenHidesTheArabic() {
        let hidden = block(showArabic: false)
        #expect(!hidden.isArabicVisible)
        #expect(hidden.parts == [.revealLink, .transliteration, .english, .source])
        #expect(!hidden.parts.contains(.arabic))
    }

    @Test("QA 4.4 the reveal link has a 44 pt target")
    func revealLinkHas44PointTarget() {
        #expect(InlineLinkButton.minimumHeight >= 44)
    }

    @Test func revealedShowsTheArabicInPlace() {
        let revealed = block(showArabic: false, startsRevealed: true)
        #expect(revealed.isArabicVisible)
        #expect(revealed.parts == [.arabic, .transliteration, .english, .source])
    }

    @Test func theSettingOnShowsTheArabicWhateverTheRevealState() {
        #expect(block(showArabic: true, startsRevealed: false).isArabicVisible)
    }
}
