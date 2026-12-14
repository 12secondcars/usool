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
            suhurEnds: .init(label: Samples.fastingSuhurLabel, value: suhur),
            iftar: .init(label: Samples.fastingIftarLabel, value: iftar),
            length: .init(label: Samples.fastingLengthLabel, value: length),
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
        let rows = card().rowViews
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
        #expect(ViewReflection.attachments(in: card().rowViews[0]).allSatisfy { !$0.has(.isHeader) })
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
            title: "T", suhurEnds: .init(label: "A", value: "1"), iftar: .init(label: "B", value: "2"),
            length: .init(label: "C", value: "3"), note: "N"
        )
        let shown = ViewReflection.texts(in: other).map(\.string)
        #expect(shown.contains("T") && shown.contains("N"))
        #expect(!shown.contains(Samples.fastingNote) && !shown.contains(Samples.fastingTitle))
        let spoken = other.rowViews.flatMap { ViewReflection.attachments(in: $0).flatMap(\.labels) }
        #expect(spoken == ["A, 1", "B, 2", "C, 3"])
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

    private static let smallPhoneContentWidth: CGFloat = 375 - 2 * 20 - 2 * UsoolSpace.scale[8]

    @Test("A11Y-5 at AX5 on 375 pt no word of the card breaks mid-word and formatted times keep one line")
    func noWordBreaksMidWordAtAX5() {
        let textSize = DynamicTypeSize.accessibility5
        let suhur = Self.formatted(hour: 6, minute: 4)
        let iftar = Self.formatted(hour: 16, minute: 43)
        #expect(iftar.contains("\u{202F}"))
        let sut = card(suhur: suhur, iftar: iftar)
        let width = Self.smallPhoneContentWidth
        // A word wider than the line is the only thing that breaks mid-word.
        let sentences = [
            Samples.fastingTitle, Samples.fastingSuhurLabel, Samples.fastingIftarLabel, Samples.fastingLengthLabel,
            Samples.fastingNote,
        ]
        let words = sentences.flatMap { $0.split(separator: " ").map(String.init) }
            + [suhur, iftar, Samples.fastingLength]
        for word in words {
            let size = LayoutMeasure.size(
                of: UsoolText(verbatim: word, style: .caption, weight: .bold), width: nil, textSize: textSize
            )
            #expect(size.width <= width, "\(word) is \(size.width) pt")
        }
        // Each row is label and value side by side, or stacked: the value is never squeezed to a second line.
        for row in sut.rowViews {
            let label = LayoutMeasure.size(of: row.labelText, width: nil, textSize: textSize)
            let value = LayoutMeasure.size(of: row.valueText, width: nil, textSize: textSize)
            let labelWrapped = LayoutMeasure.size(of: row.labelText, width: width, textSize: textSize)
            let size = LayoutMeasure.size(of: row, width: width, textSize: textSize)
            let sideBySide = label.width + FastingRow.minimumGap + value.width <= width
            let expected = sideBySide
                ? max(label.height, value.height)
                : labelWrapped.height + FastingRow.stackedSpacing + value.height
            #expect(abs(size.height - expected) < 1, "\(row.label): \(size.height) vs \(expected)")
        }
    }
}
