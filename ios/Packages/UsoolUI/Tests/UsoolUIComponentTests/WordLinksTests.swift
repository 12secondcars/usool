import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("WordLinks")
struct WordLinksTests {
    private var links: WordLinks {
        WordLinks(words: WordLinks.Word.samples, onSelect: { _ in })
    }

    @Test func fourWordsAtDefaultAndAX3() {
        assertSnapshot(of: links.padding(22), name: "wordlinks_four")
    }

    @Test func wrapsWithoutClippingAtAX5() {
        assertSnapshot(of: links.padding(22), name: "wordlinks_four", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func choosingAChipReportsThatWordsId() {
        var chosen: [String] = []
        let links = WordLinks(words: WordLinks.Word.samples, onSelect: { chosen.append($0) })
        links.select(WordLinks.Word.samples[1])
        links.select(WordLinks.Word.samples[3])
        #expect(chosen == ["word.2", "word.4"])
    }

    @Test func chipTextShowsTheWordAndItsMeaning() {
        #expect(WordLinks.Word.samples[0].chipText == "islam · surrender")
    }

    @Test func voiceOverSpeaksTheWordWithoutTheDotSeparator() {
        #expect(WordLinks.Word.samples[0].spokenText == "islam, surrender")
    }

    @Test func everyChipHasA44PointTarget() {
        #expect(WordLinks.minimumChipHeight >= 44)
    }

    @Test func chipTextMeetsContrastOnTheGreenTint() {
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Surface.greenTint) >= 4.5)
    }

    @Test func titleAndHintComeFromTheStringCatalog() {
        #expect(WordLinks.title == "Words from this lesson")
        #expect(WordLinks.hint == "Opens this word in Words")
    }

    // G1-48: a word with one label shows that label alone, with no dangling separator.
    @Test func aSingleLabelWordShowsNoTrailingSeparator() {
        let word = WordLinks.Word(id: "word.5", label: "wudu")
        #expect(word.chipText == "wudu")
        #expect(word.spokenText == "wudu")
        #expect(word.transliteration == "wudu")
    }

    @Test func aWordWithAMeaningStillJoinsBothHalves() {
        #expect(WordLinks.Word.samples[2].chipText == "ihsan · excellence")
    }

    @Test func singleLabelChipsAndMeaningChipsSitTogether() {
        let words = [WordLinks.Word(id: "word.5", label: "wudu")] + WordLinks.Word.samples
        assertSnapshot(of: WordLinks(words: words, onSelect: { _ in }).padding(22), name: "wordlinks_single_label")
    }
}
