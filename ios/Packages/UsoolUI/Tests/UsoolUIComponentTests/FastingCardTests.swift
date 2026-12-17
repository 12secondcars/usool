import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("FastingCard")
struct FastingCardTests {
    private typealias Samples = PreviewSamples

    private func card(
        suhur: String = Samples.fastingSuhur, iftar: String = Samples.fastingIftar,
        length: String = Samples.fastingLength
    ) -> FastingCard {
        FastingCard(
            title: Samples.fastingTitle,
            suhurEnds: .init(label: Samples.fastingSuhurLabel, value: suhur, spokenValue: suhur),
            iftar: .init(label: Samples.fastingIftarLabel, value: iftar, spokenValue: iftar),
            length: .init(label: Samples.fastingLengthLabel, value: length, spokenValue: Samples.fastingLengthSpoken),
            note: Samples.fastingNote
        )
    }

    /// Half of the 375 pt phone's content width: the Prayer tab puts this card beside the qiblah card.
    private var halfWidth: CGFloat { 162 }

    // MARK: Snapshots

    @Test func fullWidthAtDefaultAndAX3() {
        assertSnapshot(of: card().padding(20), name: "fasting_full", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func fullWidthAtAX5() {
        assertSnapshot(of: card().padding(20), name: "fasting_full_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func halfWidthAtDefault() {
        assertSnapshot(
            of: card().frame(width: halfWidth).padding(20), name: "fasting_half", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // MARK: What VoiceOver says (one element per line of information)

    @Test("A11Y-3 each time is one element with its label: the label and value are not two stops")
    func rowsAreOneElementEach() {
        let rows = card().rowViews()
        #expect(rows.count == 3)
        let labels = rows.flatMap { ViewReflection.attachments(in: $0).flatMap(\.labels) }
        #expect(labels == ["Suhur ends, 6:04 AM", "Iftar, 4:43 PM", "Length, 10h 39m"])
        for row in rows {
            #expect(ViewReflection.attachments(in: row).filter { !$0.labels.isEmpty }.count == 1)
        }
    }

    @Test("A11Y-3 the kicker is a heading; the rows are not")
    func kickerIsAHeader() {
        #expect(ViewReflection.attachments(in: card()).contains { $0.has(.isHeader) })
        #expect(ViewReflection.attachments(in: card().rowViews()[0]).allSatisfy { !$0.has(.isHeader) })
        // Positive control: the reader sees a header when there is one.
        #expect(ViewReflection.attachments(in: Text(verbatim: "x").accessibilityAddTraits(.isHeader)).count == 1)
    }

    @Test("A11Y-3 the note is read as it is printed: it is a text VoiceOver can reach")
    func noteIsReachable() {
        let texts = ViewReflection.texts(in: card())
        #expect(texts.first { $0.string == Samples.fastingNote }?.hiddenFromVoiceOver == false)
        #expect(texts.first { $0.string == Samples.fastingTitle }?.hiddenFromVoiceOver == false)
    }

    @Test("every word on the card is an input: a different card shows and says different words")
    func everythingIsAnInput() {
        let other = FastingCard(
            title: "T", suhurEnds: .init(label: "A", value: "1", spokenValue: "one"),
            iftar: .init(label: "B", value: "2", spokenValue: "two"),
            length: .init(label: "C", value: "3", spokenValue: "three"), note: "N"
        )
        let shown = ViewReflection.texts(in: other).map(\.string)
        #expect(shown.contains("T") && shown.contains("N"))
        #expect(!shown.contains(Samples.fastingNote) && !shown.contains(Samples.fastingTitle))
        let spoken = other.rowViews().flatMap { ViewReflection.attachments(in: $0).flatMap(\.labels) }
        // What VoiceOver says is the caller's spoken value, not the printed one (and the printed one is still drawn).
        #expect(spoken == ["A, one", "B, two", "C, three"])
        #expect(ViewReflection.texts(in: other.rowViews()[0]).map(\.string).contains("1"))
    }

    // MARK: Layout

    @Test("the card is a standard Card (the frame's 14 pt padding sits between the two compact options)")
    func usesStandardCard() {
        var found: [CardVariant] = []
        ViewReflection.walk(card(), hidden: false, intoBodies: false) { node, _ in
            guard String(describing: type(of: node)).hasPrefix("Card<") else { return }
            found += Mirror(reflecting: node).children.compactMap {
                $0.label == "variant" ? $0.value as? CardVariant : nil
            }
        }
        #expect(found == [.standard])
    }

    /// A time as the app formats it: a narrow no-break space before AM or PM.
    private static func formatted(hour: Int, minute: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SnapshotSettings.timeZone
        let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: hour, minute: minute))!
        return date.formatted(
            Date.FormatStyle(
                date: .omitted, time: .shortened, locale: SnapshotSettings.locale, timeZone: SnapshotSettings.timeZone
            )
        )
    }

    /// Times as Canada formats them (en_CA: "6:04 a.m."), from fixed components.
    private var canadianValues: [String] {
        [Self.formatted(hour: 6, minute: 4), Self.formatted(hour: 16, minute: 43), Samples.fastingLength]
    }

    private func canadianCard() -> FastingCard {
        card(suhur: canadianValues[0], iftar: canadianValues[1], length: canadianValues[2])
    }

    /// The card's height with every row side by side, with every row stacked, and with a mix (the first stacked).
    private struct Heights {
        let side: CGFloat
        let stacked: CGFloat
        let mixedFirstStacked: CGFloat
    }

    /// The height the card has when every row is side by side, or every row is stacked, at this card width.
    private func expectedHeights(values: [String], cardWidth: CGFloat, textSize: DynamicTypeSize) -> Heights {
        let padding = CardMetrics.padding(.standard, compact: false)
        let width = cardWidth - padding.leading - padding.trailing
        let kicker = LayoutMeasure.size(
            of: UsoolText(verbatim: Samples.fastingTitle, style: .kicker), width: width, textSize: textSize
        ).height
        let note = LayoutMeasure.size(
            // The note is the one text the frame gives a line height (Times.dc.html:79), so it is set declared.
            of: UsoolText(verbatim: Samples.fastingNote, style: .micro, weight: .regular, lineHeight: .declared),
            width: width, textSize: textSize
        ).height
        let labels = [Samples.fastingSuhurLabel, Samples.fastingIftarLabel, Samples.fastingLengthLabel]
        let lines: [(String, String)] = zip(labels, values).map { ($0, $1) }
        let side = lines.map { line -> CGFloat in
            let label = LayoutMeasure.size(
                of: UsoolText(verbatim: line.0, style: .caption, weight: .regular), width: nil, textSize: textSize
            )
            let value = LayoutMeasure.size(
                of: UsoolText(verbatim: line.1, style: .caption, weight: .bold), width: nil, textSize: textSize
            )
            return max(label.height, value.height)
        }
        let stacked = lines.map { line -> CGFloat in
            let label = LayoutMeasure.size(
                of: UsoolText(verbatim: line.0, style: .caption, weight: .regular), width: width, textSize: textSize
            )
            let value = LayoutMeasure.size(
                of: UsoolText(verbatim: line.1, style: .caption, weight: .bold), width: nil, textSize: textSize
            )
            return label.height + FastingRow.stackedSpacing + value.height
        }
        let chrome = padding.top + padding.bottom + kicker + note + 4 * UsoolSpace.scale[3]
        return Heights(
            side: chrome + side.reduce(0, +), stacked: chrome + stacked.reduce(0, +),
            mixedFirstStacked: chrome + stacked[0] + side[1] + side[2]
        )
    }

    @Test("A11Y-5 the card decides the layout once: all rows stacked or all side by side, never a mix")
    func oneLayoutForEveryRow() {
        let sut = canadianCard()
        var sawBoth = false
        let cardWidths: [CGFloat] = [402 - 40, 375 - 40, 162]
        let textSizes: [DynamicTypeSize] = [.large, .accessibility1, .accessibility3, .accessibility5]
        for textSize in textSizes {
            for cardWidth in cardWidths {
                let expected = expectedHeights(values: canadianValues, cardWidth: cardWidth, textSize: textSize)
                let height = LayoutMeasure.size(of: sut, width: cardWidth, textSize: textSize).height
                let isSide = abs(height - expected.side) < 1
                let isStacked = abs(height - expected.stacked) < 1
                #expect(isSide || isStacked, "\(textSize) at \(cardWidth): \(height) vs \(expected)")
                if textSize.isAccessibilitySize {
                    #expect(isStacked, "accessibility sizes stack every row (03 section 8): \(textSize) \(cardWidth)")
                }
                sawBoth = sawBoth || (isSide && !isStacked) || (isStacked && !isSide)
            }
        }
        // Positive control: the two layouts are different heights, so the check above can tell them apart.
        let probe = expectedHeights(values: canadianValues, cardWidth: 375 - 40, textSize: .large)
        #expect(abs(probe.side - probe.stacked) > 1)
        #expect(sawBoth)
    }

    @Test("A11Y-5 half width at the default size, with Canadian times: the three rows share one layout")
    func halfWidthCanadianTimesShareOneLayout() {
        let sut = canadianCard()
        #expect(canadianValues[0].contains("\u{202F}"), "formatted by en_CA, no-break space: \(canadianValues[0])")
        let expected = expectedHeights(values: canadianValues, cardWidth: halfWidth, textSize: .large)
        let height = LayoutMeasure.size(of: sut, width: halfWidth, textSize: .large).height
        #expect(abs(height - expected.side) < 1 || abs(height - expected.stacked) < 1, "\(height) vs \(expected)")
        assertSnapshot(
            of: sut.frame(width: halfWidth).padding(20), name: "fasting_half_ca", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    /// Words that are drawn in one text style.
    private struct WordGroup {
        let words: [String]
        let style: UsoolFont.Style
        let weight: UsoolFonts.SansWeight?
    }

    private static let smallPhoneContentWidth: CGFloat = 375 - 2 * 20 - 2 * UsoolSpace.scale[8]

    @Test("A11Y-5 at AX5 on 375 pt no word of the card breaks mid-word and formatted times keep one line")
    func noWordBreaksMidWordAtAX5() {
        let textSize = DynamicTypeSize.accessibility5
        let suhur = Self.formatted(hour: 6, minute: 4)
        let iftar = Self.formatted(hour: 16, minute: 43)
        #expect(iftar.contains("\u{202F}"))
        let sut = card(suhur: suhur, iftar: iftar)
        let width = Self.smallPhoneContentWidth
        // A word wider than the line is the only thing that breaks mid-word. Each word is measured in the style it is
        // drawn in: the kicker, the labels (.caption), the values (.caption bold) and the note (.micro).
        func words(_ sentences: String...) -> [String] {
            sentences.flatMap { $0.split(separator: " ").map(String.init) }
        }
        let drawn: [WordGroup] = [
            WordGroup(words: words(Samples.fastingTitle), style: .kicker, weight: nil),
            WordGroup(
                words: words(Samples.fastingSuhurLabel, Samples.fastingIftarLabel, Samples.fastingLengthLabel),
                style: .caption, weight: .regular
            ),
            WordGroup(words: [suhur, iftar, Samples.fastingLength], style: .caption, weight: .bold),
            WordGroup(words: words(Samples.fastingNote), style: .micro, weight: .regular),
        ]
        for group in drawn {
            for word in group.words {
                let size = LayoutMeasure.size(
                    of: UsoolText(verbatim: word, style: group.style, weight: group.weight), width: nil,
                    textSize: textSize
                )
                #expect(size.width <= width, "\(word) is \(size.width) pt")
            }
        }
        // A stacked row is label over value, the value never squeezed to a second line.
        for row in sut.rowViews(.stacked) {
            let value = LayoutMeasure.size(of: row.valueText, width: nil, textSize: textSize)
            let labelWrapped = LayoutMeasure.size(of: row.labelText, width: width, textSize: textSize)
            let size = LayoutMeasure.size(of: row, width: width, textSize: textSize)
            let expected = labelWrapped.height + FastingRow.stackedSpacing + value.height
            #expect(abs(size.height - expected) < 1, "\(row.label): \(size.height) vs \(expected)")
        }
    }
}
