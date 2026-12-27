import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("AvoidTimesList")
struct AvoidTimesListTests {
    private typealias Samples = PreviewSamples

    private func list(count: Int = 3) -> AvoidTimesList {
        AvoidTimesList(
            title: Samples.avoidTitle,
            items: (0..<count).map {
                .init(
                    label: Samples.avoidLabels[$0 % 3], span: Samples.avoidSpans[$0 % 3],
                    spokenSpan: Samples.avoidSpokenSpans[$0 % 3]
                )
            }
        )
    }

    // MARK: Snapshots

    @Test func atDefaultAndAX3() {
        assertSnapshot(of: list().padding(20), name: "avoid_three", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5() {
        assertSnapshot(of: list().padding(20), name: "avoid_three_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func oneAndFourSpansAtDefault() {
        assertSnapshot(
            of: VStack(spacing: 12) { list(count: 1); list(count: 4) }.padding(20), name: "avoid_one_four",
            sizes: [.standard], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // MARK: Exactly the spans it is given

    @Test("G2-12 it renders exactly the spans it is given, not three")
    func rendersWhatItIsGiven() {
        for count in [0, 1, 3, 4, 5] {
            #expect(list(count: count).rowViews.count == count)
        }
    }

    // MARK: What VoiceOver says

    @Test("A11Y-3 each span is one element: label and span together, never two stops")
    func rowsAreOneElementEach() {
        let rows = list().rowViews
        let labels = rows.flatMap { ViewReflection.attachments(in: $0).flatMap(\.labels) }
        #expect(labels == ["Sunrise, 7:29–7:44", "Before noon, 11:56–12:06", "Sunset, 4:28–4:43"])
        for row in rows {
            #expect(ViewReflection.attachments(in: row).filter { !$0.labels.isEmpty }.count == 1)
        }
    }

    @Test("A11Y-3 the title is a heading; the rows are not")
    func titleIsAHeader() {
        #expect(ViewReflection.attachments(in: list()).contains { $0.has(.isHeader) })
        #expect(ViewReflection.attachments(in: list().rowViews[0]).allSatisfy { !$0.has(.isHeader) })
        #expect(ViewReflection.attachments(in: Text(verbatim: "x").accessibilityAddTraits(.isHeader)).count == 1)
    }

    @Test("every word is an input")
    func everythingIsAnInput() {
        let other = AvoidTimesList(title: "T", items: [.init(label: "L", span: "S", spokenSpan: "spoken S")])
        let spoken = other.rowViews.flatMap { ViewReflection.attachments(in: $0).flatMap(\.labels) }
        // What VoiceOver says is the caller's spoken span; the printed one is still drawn.
        #expect(spoken == ["L, spoken S"])
        #expect(ViewReflection.texts(in: other.rowViews[0]).map(\.string).contains("S"))
        let shown = ViewReflection.texts(in: other).map(\.string)
        #expect(shown.contains("T"))
        #expect(!shown.contains(Samples.avoidTitle))
    }

    // MARK: Layout

    @Test("the list sits on the gold tint card, compact (12 pt and 16 pt padding, 8 pt between rows)")
    func usesCompactTintGoldCard() {
        var found: [(CardVariant, Bool)] = []
        ViewReflection.walk(list(), hidden: false, intoBodies: false) { node, _ in
            guard String(describing: type(of: node)).hasPrefix("Card<") else { return }
            let children = Dictionary(
                uniqueKeysWithValues: Mirror(reflecting: node).children.compactMap { child in
                    child.label.map { ($0, child.value) }
                }
            )
            if let variant = children["variant"] as? CardVariant, let compact = children["compact"] as? Bool {
                found.append((variant, compact))
            }
        }
        #expect(found.count == 1)
        #expect(found.first?.0 == .tintGold)
        #expect(found.first?.1 == true)
    }

    private static func contentWidth(phone: CGFloat) -> CGFloat { phone - 2 * 20 - 2 * UsoolSpace.scale[8] }

    @Test("A11Y-5 at AX5 on 375 pt the longest span and label stay whole and the rows stack, each at its own height")
    func noWordBreaksMidWordAtAX5() {
        let textSize = DynamicTypeSize.accessibility5
        let width = Self.contentWidth(phone: 375)
        let sut = list()
        for (label, span) in zip(Samples.avoidLabels, Samples.avoidSpans) {
            for word in label.split(separator: " ").map(String.init) {
                let size = LayoutMeasure.size(
                    of: UsoolText(verbatim: word, style: .micro, weight: .bold), width: nil, textSize: textSize
                )
                #expect(size.width <= width, "\(word) is \(size.width) pt")
            }
            let size = LayoutMeasure.size(
                of: UsoolText(verbatim: span, style: .caption, weight: .bold), width: nil, textSize: textSize
            )
            #expect(size.width <= width, "\(span) is \(size.width) pt")
        }
        let rows = sut.rowViews.map { LayoutMeasure.size(of: $0, width: width, textSize: textSize).height }
        let title = LayoutMeasure.size(of: sut.titleText, width: width, textSize: textSize).height
        let gaps = CGFloat(rows.count) * CardMetrics.rowSpacing(compact: true)
        let padding = CardMetrics.padding(.tintGold, compact: true)
        let expected = padding.top + padding.bottom + title + gaps + rows.reduce(0, +)
        let size = LayoutMeasure.size(of: sut, width: width + padding.leading + padding.trailing, textSize: textSize)
        #expect(abs(size.height - expected) < 1, "\(size.height) vs \(expected)")
    }

    @Test("A11Y-5 at the default size the three spans sit side by side on both phones: one row, not stacked")
    func columnsAtDefault() {
        for phone in [CGFloat(375), 402] {
            let width = Self.contentWidth(phone: phone)
            let padding = CardMetrics.padding(.tintGold, compact: true)
            let row = LayoutMeasure.size(of: list().columnsRow, width: width).height
            let title = LayoutMeasure.size(of: list().titleText, width: width).height
            let size = LayoutMeasure.size(of: list(), width: width + padding.leading + padding.trailing)
            let expected = padding.top + padding.bottom + title + CardMetrics.rowSpacing(compact: true) + row
            #expect(abs(size.height - expected) < 1, "\(phone): \(size.height) vs \(expected)")
        }
    }

    @Test("A11Y-5 a long label wraps inside the line: at AX5 on 375 pt the row is no wider than the line")
    func longLabelWraps() {
        let textSize = DynamicTypeSize.accessibility5
        let width = Self.contentWidth(phone: 375)
        let long = "Label label label label label"   // synthetic, not religious text
        let row = AvoidTimeRow(label: long, span: Samples.avoidSpans[0], spokenSpan: Samples.avoidSpans[0])
        let size = LayoutMeasure.size(of: row, width: width, textSize: textSize)
        #expect(size.width <= width + 0.5, "the row is \(size.width) pt on a \(width) pt line")
        let oneLine = LayoutMeasure.size(
            of: UsoolText(verbatim: "Label", style: .micro, weight: .bold), width: nil, textSize: textSize
        ).height
        let label = LayoutMeasure.size(
            of: UsoolText(verbatim: long, style: .micro, weight: .bold), width: width, textSize: textSize
        )
        #expect(label.height > oneLine * 1.5, "positive control: this label does need more than one line")
        let span = LayoutMeasure.size(
            of: UsoolText(verbatim: Samples.avoidSpans[0], style: .caption, weight: .bold), width: nil,
            textSize: textSize
        ).height
        #expect(size.height >= label.height + UsoolSpace.scale[1] + span - 1, "the label wraps in the row")
        // The whole list stays within the card too.
        let list = AvoidTimesList(
            title: Samples.avoidTitle,
            items: [.init(label: long, span: Samples.avoidSpans[0], spokenSpan: Samples.avoidSpans[0])]
        )
        let padding = CardMetrics.padding(.tintGold, compact: true)
        let card = LayoutMeasure.size(of: list, width: width + padding.leading + padding.trailing, textSize: textSize)
        #expect(card.width <= width + padding.leading + padding.trailing + 0.5)
    }

    @Test("with no spans the list draws nothing: no card, no title, no size; one span draws the card")
    func emptyListDrawsNothing() {
        let none = list(count: 0)
        let empty = LayoutMeasure.size(of: none, width: 335)
        #expect(empty.width == 0 && empty.height == 0, "an empty list is \(empty)")
        #expect(!ViewReflection.texts(in: none).contains { $0.string == Samples.avoidTitle })
        // Positive control: the same measurement and the same reading see a list that has a span.
        let one = list(count: 1)
        let drawn = LayoutMeasure.size(of: one, width: 335)
        #expect(drawn.height > 0 && drawn.width > 0)
        #expect(ViewReflection.texts(in: one).contains { $0.string == Samples.avoidTitle })
    }
}
