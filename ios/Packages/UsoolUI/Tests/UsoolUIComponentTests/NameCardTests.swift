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
            String(Samples.firstName.number), Samples.firstName.transliteration, Samples.firstName.english,
            Samples.firstName.meaning,
        ])
    }

    @Test("G2-13 the Arabic goes through ArabicText, in the .s style, unchanged scalar for scalar, in the Arabic voice")
    func arabic() {
        let name = Samples.firstName
        let given = ArabicReading.given(in: card(name))
        #expect(given.count == 1)
        #expect(given.first.map { ArabicReading.scalars($0.text) } == ArabicReading.scalars(name.arabic))
        #expect(given.first?.style == .s)
        let drawn = ArabicReading.drawn(in: card(name))
        #expect(drawn.count == 1)
        #expect(drawn.first.map { ArabicReading.scalars(String($0.characters)) } == ArabicReading.scalars(name.arabic))
        #expect(drawn.first?.runs.allSatisfy { $0.speechLanguage == "ar" } == true)
        // Positive control: a run that was not tagged is seen as untagged.
        #expect(AttributedString(name.transliteration).runs.allSatisfy { $0.speechLanguage == nil })
        let other = ArabicReading.given(in: card(Samples.lastName))
        #expect(other.first.map { ArabicReading.scalars($0.text) } == ArabicReading.scalars(Samples.lastName.arabic))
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

    /// Where the badge (the only green-tint shape) and the transliteration (the only black text) were drawn.
    private func placement(of name: PreviewName, at size: DynamicTypeSize) throws -> (badge: CGRect, title: CGRect) {
        let pixels = try #require(RenderedPixels(
            SnapshotRenderer.render(card(name).padding(20).dynamicTypeSize(size))
        ))
        let badge = try #require(pixels.solidBounds(of: UsoolColor.Surface.greenTint, minimumRun: 3))
        let title = try #require(pixels.bounds { $0.allSatisfy { $0 < 60 } })
        return (badge, title)
    }

    @Test("G2-13 the badge is beside the text below the accessibility sizes and above it from them")
    func badgePlacement() throws {
        let beside = try placement(of: Samples.firstName, at: .xxxLarge)
        #expect(beside.badge.maxX <= beside.title.minX, "badge \(beside.badge), title \(beside.title)")
        let above = try placement(of: Samples.firstName, at: .accessibility1)
        #expect(above.badge.maxY <= above.title.minY, "badge \(above.badge), title \(above.title)")
        // At the stacked size the text has the whole width: it starts where the badge starts.
        #expect(abs(above.badge.minX - above.title.minX) < 6, "badge \(above.badge), title \(above.title)")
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

    @Test("G2-13 the badge is drawn at least 30 pt, wide enough for two digits, and grows with the text")
    func badge() throws {
        let one = try placement(of: Samples.firstName, at: .large).badge
        let two = try placement(of: Samples.lastName, at: .large).badge
        let large = try placement(of: Samples.firstName, at: .accessibility3).badge
        #expect(one.height >= 28 && one.height <= 31, "one digit: \(one)")
        #expect(one.width >= 28, "one digit: \(one)")
        #expect(two.width >= one.width, "two digits \(two) against one \(one)")
        #expect(two.height >= 28 && two.height <= 31, "two digits: \(two)")
        #expect(large.height > one.height * 1.3 && large.width > one.width * 1.3, "AX3 \(large) against \(one)")
    }
}
