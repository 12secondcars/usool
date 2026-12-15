import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("WordCard")
struct WordCardTests {
    private typealias Samples = PreviewSamples
    private let locale = Locale(identifier: "en_CA")

    private func card(_ word: PreviewWord, isHighlighted: Bool = false) -> WordCard {
        WordCard(
            transliteration: word.transliteration, english: word.english, arabic: word.arabic,
            definition: word.definition, isHighlighted: isHighlighted
        )
    }

    /// The row where the frame draws it: in the one bordered list.
    private func list(_ word: PreviewWord, isHighlighted: Bool = false) -> some View {
        BorderedList(inset: BorderedListInset.wordsAndNames) { card(word, isHighlighted: isHighlighted) }
    }

    private let sizes: [SnapshotTextSize] = [.standard, .ax3, .ax5]
    private let phones: [SnapshotDevice] = [.iPhone17, .iPhoneSE]

    @Test func shortWord() {
        assertSnapshot(
            of: list(Samples.secondWord).padding(20), name: "wordcard_short", sizes: sizes, devices: phones
        )
    }

    @Test func longestDefinition() {
        assertSnapshot(
            of: list(Samples.longestDefinitionWord).padding(20), name: "wordcard_longdef", sizes: sizes,
            devices: phones
        )
    }

    @Test func longestTransliteration() {
        assertSnapshot(
            of: list(Samples.longestTransliterationWord).padding(20), name: "wordcard_longtranslit", sizes: sizes,
            devices: phones
        )
    }

    @Test func highlighted() {
        assertSnapshot(
            of: list(Samples.firstWord, isHighlighted: true).padding(20), name: "wordcard_highlighted", sizes: sizes,
            devices: phones
        )
    }

    @Test func threeInAListTheSecondHighlighted() {
        // Three rows at AX5 are taller than the renderer can draw: the AX5 pictures are the single rows above.
        assertSnapshot(
            of: BorderedList(inset: BorderedListInset.wordsAndNames) {
                card(Samples.secondWord)
                card(Samples.firstWord, isHighlighted: true)
                card(Samples.longestTransliterationWord)
            }.padding(20),
            name: "wordcard_list", sizes: [.standard, .ax3], devices: phones
        )
    }

    @Test("G2-13 the Arabic goes through ArabicText, in the .s style, unchanged scalar for scalar, in the Arabic voice")
    func arabicIsArabicText() {
        let word = Samples.firstWord
        let given = ArabicReading.given(in: card(word))
        #expect(given.count == 1)
        #expect(given.first.map { ArabicReading.scalars($0.text) } == ArabicReading.scalars(word.arabic))
        #expect(given.first?.style == .s)
        #expect(ViewReflection.values(of: ArabicText.self, in: card(word)).allSatisfy { !$0.isHidden })
        // What it draws: the same scalars, every run tagged for the Arabic voice.
        let drawn = ArabicReading.drawn(in: card(word))
        #expect(drawn.count == 1)
        #expect(drawn.first.map { ArabicReading.scalars(String($0.characters)) } == ArabicReading.scalars(word.arabic))
        #expect(drawn.first?.runs.allSatisfy { $0.speechLanguage == "ar" } == true)
        // Positive control: a run that was not tagged is seen as untagged.
        #expect(AttributedString(word.transliteration).runs.allSatisfy { $0.speechLanguage == nil })
        // A different Arabic string is a different input (the card does not carry its own).
        let other = ArabicReading.given(in: card(Samples.secondWord))
        #expect(other.first.map { ArabicReading.scalars($0.text) } == ArabicReading.scalars(Samples.secondWord.arabic))
        #expect(other.first.map { ArabicReading.scalars($0.text) } != ArabicReading.scalars(word.arabic))
    }

    @Test("A11Y-3 VoiceOver reads the transliteration and English, then the Arabic, then the definition")
    func readingOrder() {
        var order: [String] = []
        ViewReflection.walk(card(Samples.firstWord), hidden: false) { node, _ in
            if node is TwoStyleTitle { order.append("title") }
            if node is ArabicText { order.append("arabic") }
            if let text = node as? UsoolText { _ = text; order.append("text") }
        }
        #expect(order == ["title", "arabic", "text"], "\(order)")
    }

    @Test("A11Y-3 the title is read with a comma, not the middle dot the eye sees")
    func spokenTitle() {
        let spoken = "\(Samples.firstWord.transliteration), \(Samples.firstWord.english)"
        #expect(card(Samples.firstWord).spokenTitle(locale: locale) == spoken)
        let labels = ViewReflection.attachments(in: card(Samples.firstWord)).flatMap(\.labels)
        #expect(labels == [spoken])
    }

    @Test("G2-41 the middle dot never starts a line: it is joined to the transliteration by a no-break space")
    func dotStaysWithTheTransliteration() throws {
        let titles = ViewReflection.values(of: TwoStyleTitle.self, in: card(Samples.firstWord))
        let title = try #require(titles.first)
        let runs = Mirror(reflecting: title).children.compactMap { $0.value as? TwoStyleTitle.Run }
        #expect(runs.count == 2)
        #expect(runs.first?.text == Samples.firstWord.transliteration + "\u{00A0}")
        #expect(runs.last?.text == "· " + Samples.firstWord.english)
    }

    @Test("A11Y-3 a highlighted row is not announced as selected: the list is not selectable (G3 moves focus to it)")
    func highlightIsNotSelected() {
        let highlighted = ViewReflection.attachments(in: card(Samples.firstWord, isHighlighted: true))
        let plain = ViewReflection.attachments(in: card(Samples.firstWord))
        #expect(!highlighted.contains { $0.has(.isSelected) })
        #expect(!plain.contains { $0.has(.isSelected) })
        // Positive control: the reader sees the trait when it is there.
        #expect(ViewReflection.attachments(in: Text(verbatim: "x").accessibilityAddTraits(.isSelected)).contains {
            $0.has(.isSelected)
        })
    }

    @Test("A11Y-6 the highlight is not colour only: a plain row draws no border and a highlighted one a 2 pt border")
    func highlightHasABorder() {
        // `ViewReflection` does not enter an overlay's content, so look inside each overlay modifier for stroke styles.
        func strokes(in node: Any, _ depth: Int = 0) -> [CGFloat] {
            guard depth < 14 else { return [] }
            if let style = node as? StrokeStyle { return [style.lineWidth] }
            return Mirror(reflecting: node).children.flatMap { strokes(in: $0.value, depth + 1) }
        }
        func widths(_ view: some View) -> [CGFloat] {
            var found: [CGFloat] = []
            ViewReflection.walk(view, hidden: false) { node, _ in
                if String(describing: type(of: node)).hasPrefix("_OverlayModifier") { found += strokes(in: node) }
            }
            return found
        }
        #expect(widths(card(Samples.firstWord)).isEmpty)
        #expect(widths(card(Samples.firstWord, isHighlighted: true)) == [WordCard.highlightedBorderWidth])
        #expect(WordCard.highlightedBorderWidth == 2)
    }

    @Test("G2-13 the Arabic sits at the trailing end beside the title, and under it from the accessibility sizes")
    func arabicPlacement() throws {
        // The shortest title, so it never wraps and the English is one short run: "Allah", "God", then the Arabic.
        let word = Samples.secondWord
        struct Picture { let title: CGRect; let below: CGRect?; let right: CGFloat }
        func picture(_ size: DynamicTypeSize) throws -> Picture {
            let pixels = try #require(RenderedPixels(
                SnapshotRenderer.render(card(word).padding(20).dynamicTypeSize(size))
            ))
            let title = try #require(pixels.bounds { $0.allSatisfy { $0 < 60 } })
            // Green pixels more than 10 pt under the title's baseline: the Arabic, when it is on its own line.
            let below = pixels.bounds(rows: (title.maxY + 10)...(CGFloat(pixels.height) / 3)) {
                RenderedPixels.matches($0, UsoolColor.Green.s700)
            }
            let green = try #require(pixels.bounds { RenderedPixels.matches($0, UsoolColor.Green.s700) })
            return Picture(title: title, below: below, right: green.maxX)
        }
        let beside = try picture(.xxxLarge)
        let stacked = try picture(.accessibility1)
        #expect(beside.below == nil, "beside the title nothing green is under it: \(String(describing: beside.below))")
        #expect(stacked.below != nil, "from AX1 the Arabic is on its own line under the title")
        // Beside: the Arabic reaches the trailing end of the row (402 less 20 of margin).
        #expect(beside.right > 402 - 20 - 6, "\(beside.right)")
        // Stacked: it is under the title, and keeps the trailing end (Arabic runs from the right).
        #expect((stacked.below?.maxX ?? 0) > 402 - 20 - 6, "\(String(describing: stacked.below))")
        #expect((stacked.below?.minY ?? 0) > stacked.title.maxY, "\(String(describing: stacked.below))")
    }

    /// The words of a line, split where a line may break: a space or a hyphen.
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
        // The card is 335 wide (375 less 20 each side), less 14 of padding each side: the title, the Arabic (under it
        // from the accessibility sizes) and the definition each get the whole 307.
        let line = 335 - 2 * UsoolSpace.scale[7]
        let longTranslit = Samples.longestTransliterationWord
        let longDefinition = Samples.longestDefinitionWord
        for piece in pieces(longTranslit.transliteration) {
            #expect(width(of: piece, style: .bodyL, weight: .extrabold) <= line, "transliteration word \(piece)")
        }
        for piece in pieces(longTranslit.english) + pieces(longDefinition.english) {
            #expect(width(of: piece, style: .bodyXS, weight: .bold) <= line, "English word \(piece)")
        }
        for piece in pieces(longDefinition.definition) + pieces(longTranslit.definition) {
            #expect(width(of: piece, style: .caption) <= line, "definition word \(piece)")
        }
        // Positive control: the measure does see a word that is too wide.
        #expect(width(of: String(repeating: "W", count: 20), style: .bodyL, weight: .extrabold) > line)
    }
}
