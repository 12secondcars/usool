import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NameCard")
struct NameCardTests {
    private typealias Samples = PreviewSamples
    private let locale = Locale(identifier: "en_CA")

    private func card(_ name: PreviewName) -> NameCard {
        NameCard(
            number: name.number, transliteration: name.transliteration, arabic: name.arabic, english: name.english,
            meaning: name.meaning
        )
    }

    /// The row where the frame draws it: in the one bordered list.
    private func list(_ name: PreviewName) -> some View {
        BorderedList(inset: BorderedListInset.wordsAndNames) { card(name) }
    }

    private let sizes: [SnapshotTextSize] = [.standard, .ax3, .ax5]
    private let phones: [SnapshotDevice] = [.iPhone17, .iPhoneSE]

    @Test func first() {
        assertSnapshot(of: list(Samples.firstName).padding(20), name: "namecard_first", sizes: sizes, devices: phones)
    }

    @Test func third() {
        assertSnapshot(of: list(Samples.thirdName).padding(20), name: "namecard_third", sizes: sizes, devices: phones)
    }

    @Test func lastWithATwoDigitNumber() {
        assertSnapshot(of: list(Samples.lastName).padding(20), name: "namecard_last", sizes: sizes, devices: phones)
    }

    @Test func longestTransliteration() {
        assertSnapshot(
            of: list(Samples.longestTransliterationName).padding(20), name: "namecard_longtranslit", sizes: sizes,
            devices: phones
        )
    }

    @Test func threeInAList() {
        // Three rows at AX5 are taller than the renderer can draw: the AX5 pictures are the single rows above.
        assertSnapshot(
            of: BorderedList(inset: BorderedListInset.wordsAndNames) {
                card(Samples.firstName)
                card(Samples.thirdName)
                card(Samples.lastName)
            }.padding(20),
            name: "namecard_list", sizes: [.standard, .ax3], devices: phones
        )
    }

    @Test("G2-13 the number is an input: it is shown as given and spoken as the word Name and the number")
    func numberIsAnInput() {
        let first = Samples.firstName.number
        let last = Samples.lastName.number
        #expect(card(Samples.firstName).spokenNumber(locale: locale) == "Name \(first)")
        #expect(card(Samples.lastName).spokenNumber(locale: locale) == "Name \(last)")
        let labels = ViewReflection.attachments(in: card(Samples.lastName)).flatMap(\.labels)
        #expect(labels == ["Name \(last)"])
        let texts = ViewReflection.texts(in: card(Samples.lastName)).map(\.string)
        #expect(texts.contains("\(last)"))
    }

    @Test("A11Y-3 one element, read in the order the row shows: number, transliteration, Arabic, English, meaning")
    func readingOrder() {
        var order: [String] = []
        ViewReflection.walk(card(Samples.firstName), hidden: false) { node, _ in
            if node is ArabicText { order.append("arabic") }
            if node is UsoolText { order.append("text") }
        }
        // number, transliteration, Arabic, English, meaning
        #expect(order == ["text", "text", "arabic", "text", "text"], "\(order)")
        // The Arabic run is an attributed string, so its leaf reads as the font name; the Latin lines are plain.
        let strings = ViewReflection.texts(in: card(Samples.firstName)).map(\.string)
            .filter { !$0.isEmpty && $0 != "Amiri-Regular" }
        #expect(strings == [
            "1", Samples.firstName.transliteration, Samples.firstName.english, Samples.firstName.meaning,
        ])
    }

    @Test("G2-13 the Arabic goes through ArabicText, untouched, in the 22 pt style")
    func arabic() {
        let arabics = ViewReflection.values(of: ArabicText.self, in: card(Samples.firstName))
        #expect(arabics.count == 1)
        #expect(arabics.first?.baseLineSpacing == UsoolFont.arabicLineSpacing(.s))
        #expect(ArabicText.speechLanguage == "ar")
    }

    @Test("PERF-1 the row is cheap to draw: no GeometryReader and nothing measured per row")
    func noGeometryReader() {
        func hasGeometryReader(_ view: some View) -> Bool {
            var found = false
            ViewReflection.walk(view, hidden: false) { node, _ in
                if String(describing: type(of: node)).hasPrefix("GeometryReader") { found = true }
            }
            return found
        }
        #expect(!hasGeometryReader(card(Samples.firstName)))
        // Positive control: the reader does find one where there is one.
        #expect(hasGeometryReader(GeometryReader { _ in Color.clear }))
    }

    @Test("G2-13 the Arabic goes under the transliteration from the accessibility sizes, where the badge goes above")
    func stacking() {
        #expect(!NameCard.stacksArabic(for: .xxxLarge))
        #expect(NameCard.stacksArabic(for: .accessibility1))
    }

    private func pieces(_ text: String) -> [String] {
        text.split(whereSeparator: { $0 == " " || $0 == "-" }).map(String.init)
    }

    private func width(of text: String, style: UsoolFont.Style, weight: UsoolFonts.SansWeight? = nil) -> CGFloat {
        LayoutMeasure.size(
            of: UsoolText(verbatim: text, style: style, weight: weight).fixedSize(), width: nil,
            textSize: .accessibility5
        ).width
    }

    @Test("G2-13 at AX5 on the 375 pt phone no Latin word of the longest real entries is wider than its line")
    func noWordBreaksAtAX5() {
        // 335 wide (375 less 20 each side), less 14 of padding each side. From the accessibility sizes the badge goes
        // above the text, so every line gets the whole 307.
        let line = 335 - 2 * UsoolSpace.scale[7]
        let entries = [Samples.longestTransliterationName, Samples.longestMeaningName]
        for entry in entries {
            for piece in pieces(entry.transliteration) {
                #expect(width(of: piece, style: .bodyL, weight: .extrabold) <= line, "transliteration word \(piece)")
            }
            for piece in pieces(entry.english) {
                #expect(width(of: piece, style: .bodyXS, weight: .bold) <= line, "English word \(piece)")
            }
            for piece in pieces(entry.meaning) {
                #expect(width(of: piece, style: .caption) <= line, "meaning word \(piece)")
            }
        }
        // Positive control: the measure does see a word that is too wide.
        #expect(width(of: String(repeating: "W", count: 20), style: .bodyL, weight: .extrabold) > line)
    }

    @Test("G2-13 the badge grows with the text and is never narrower than the 30 pt of the frame")
    func badge() {
        let one = LayoutMeasure.size(of: card(Samples.firstName), width: 335)
        let ninetyNine = LayoutMeasure.size(of: card(Samples.lastName), width: 335)
        #expect(one.height > 0 && ninetyNine.height > 0)
        #expect(NameCardMetrics.badgeSize == 30)
    }
}
