import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ViceCard")
struct ViceCardTests {
    private typealias Samples = PreviewSamples

    private func row(_ vice: PreviewVice) -> ViceCard {
        ViceCard(
            name: vice.name, gloss: vice.gloss, description: vice.description, remedy: vice.remedy
        )
    }

    /// The markup each `RichText` in the view was given, in order (what the view hands to the drawing, not a copy).
    private func richSources(in view: some View) -> [String] {
        ViewReflection.values(of: RichText.self, in: view).compactMap { text in
            Mirror(reflecting: text).children.first { $0.label == "source" }?.value as? String
        }
    }

    private func list(_ vices: [PreviewVice]) -> some View {
        BorderedList(inset: BorderedListInset.heart) {
            ForEach(Array(vices.enumerated()), id: \.offset) { row($0.element) }
        }
    }

    private let sizes: [SnapshotTextSize] = [.standard, .ax3, .ax5]
    private let phones: [SnapshotDevice] = [.iPhone17, .iPhoneSE]

    private static func rowWidth(phone: CGFloat) -> CGFloat { phone - 2 * 20 - 2 * BorderedListInset.heart }

    // MARK: Snapshots

    @Test func firstTwoInAList() {
        // Three rows at AX5 are taller than the renderer can draw; the AX5 pictures are the single rows below.
        assertSnapshot(
            of: list([Samples.firstVice, Samples.secondVice]).padding(20), name: "vices_list",
            sizes: [.standard, .ax3], devices: phones
        )
    }

    @Test func withATermAtEverySize() {
        assertSnapshot(
            of: list([Samples.secondVice]).padding(20), name: "vices_term", sizes: sizes, devices: phones
        )
    }

    @Test func longestDescriptionAtEverySize() {
        assertSnapshot(
            of: list([Samples.longestVice]).padding(20), name: "vices_longest", sizes: sizes, devices: phones
        )
    }

    @Test func longestNameAtEverySize() {
        assertSnapshot(
            of: list([Samples.longestNameVice]).padding(20), name: "vices_longname", sizes: sizes, devices: phones
        )
    }

    // MARK: Every word is an input

    @Test("G2-14 every word is an input; the remedy is the content's own markup string, drawn by RichText")
    func everythingIsAnInput() {
        let other = ViceCard(name: "N", gloss: "G", description: "D", remedy: "**H:** R")
        #expect(ViewReflection.attachments(in: other).flatMap(\.labels).contains("N, G"))
        // The description and the remedy reach RichText as they were given, the remedy with its markers.
        #expect(richSources(in: other) == ["D", "**H:** R"])
        #expect(InlineMarkup.plain("**H:** R") == "H: R")
        let sample = Samples.secondVice
        let drawn = richSources(in: row(sample))
        #expect(drawn.count == 2)
        #expect(ArabicReading.scalars(drawn[1]) == ArabicReading.scalars(sample.remedy))
        // The heading is bold and the text is not.
        let runs = InlineMarkup.runs(drawn[1])
        #expect(runs.first?.isBold == true)
        #expect(runs.dropFirst().allSatisfy { !$0.isBold })
        #expect(!ViewReflection.attachments(in: other).flatMap(\.labels).contains(Samples.firstVice.name))
    }

    // MARK: What VoiceOver says

    @Test("A11Y-3 three stops in the order shown: the name (a heading), the description, the remedy")
    func readingOrder() {
        let all = ViewReflection.attachments(in: row(Samples.secondVice))
        #expect(all.filter { $0.has(.isHeader) }.count == 1)
        #expect(all.first { $0.has(.isHeader) }?.labels == [
            "\(Samples.secondVice.name), \(Samples.secondVice.gloss ?? "")",
        ])
        var order: [String] = []
        ViewReflection.walk(row(Samples.secondVice), hidden: false) { node, _ in
            if node is HeartEntryTitle { order.append("title") }
            if node is RichText { order.append("rich") }
        }
        #expect(order == ["title", "rich", "rich"], "\(order)")
        // Positive control: the reader sees a header on a header and not on plain text.
        #expect(ViewReflection.attachments(in: Text(verbatim: "x").accessibilityAddTraits(.isHeader)).count == 1)
        #expect(ViewReflection.attachments(in: Text(verbatim: "x")).isEmpty)
    }

    @Test("A11Y-3 the colour of the remedy panel is not the only signal: its heading says what it is")
    func remedyIsLabelledInWords() {
        // The content's remedy starts with its bold heading: the panel says what it is in words.
        let runs = InlineMarkup.runs(Samples.firstVice.remedy)
        #expect(runs.first?.isBold == true && runs.first?.text.isEmpty == false)
        #expect(InlineMarkup.plain(Samples.firstVice.remedy).hasPrefix(runs.first?.text ?? "\u{0}"))
    }

    // MARK: Layout

    @Test("the row: 12 pt above and below, 6 pt between its parts, and the remedy panel 8 by 10 pt")
    func geometry() {
        #expect(ViceCard.verticalPadding == UsoolSpace.scale[6])
        #expect(ViceCard.spacing == UsoolSpace.scale[3])
        #expect(ViceCard.remedyPadding.vertical == UsoolSpace.scale[4])
        #expect(ViceCard.remedyPadding.horizontal == UsoolSpace.scale[5])
        #expect(ViceCard.remedyRadius == UsoolRadius.s)
        for textSize in [DynamicTypeSize.large, .accessibility3] {
            let width = Self.rowWidth(phone: 402)
            let vice = Samples.secondVice
            let title = LayoutMeasure.size(
                of: HeartEntryTitle(name: vice.name, gloss: vice.gloss), width: width, textSize: textSize
            ).height
            let body = LayoutMeasure.size(
                of: RichText(vice.description, style: .bodyXS), width: width, textSize: textSize
            ).height
            let remedy = LayoutMeasure.size(
                of: RichText(vice.remedy, style: .caption, color: UsoolColor.Green.s900),
                width: width - 2 * ViceCard.remedyPadding.horizontal, textSize: textSize
            ).height
            let size = LayoutMeasure.size(of: row(vice), width: width, textSize: textSize)
            let expected = 2 * ViceCard.verticalPadding + title + body + 2 * ViceCard.spacing + remedy
                + 2 * ViceCard.remedyPadding.vertical
            #expect(abs(size.height - expected) < 1, "\(textSize): \(size.height) vs \(expected)")
        }
    }

    @Test("A11Y-5 at AX5 on 375 pt no Latin word breaks mid-word: the longest name, description and remedy fit whole")
    func noWordBreaksMidWordAtAX5() {
        let textSize = DynamicTypeSize.accessibility5
        let width = Self.rowWidth(phone: 375)
        let remedyWidth = width - 2 * ViceCard.remedyPadding.horizontal
        func widest(_ text: String, _ style: UsoolFont.Style, _ weight: UsoolFonts.SansWeight?) -> (String, CGFloat) {
            text.split(separator: " ").map(String.init).map { word in
                (word, LayoutMeasure.size(of: UsoolText(verbatim: word, style: style, weight: weight), width: nil,
                                          textSize: textSize).width)
            }.max { $0.1 < $1.1 } ?? ("", 0)
        }
        for vice in [Samples.longestNameVice, Samples.longestVice, Samples.secondVice, Samples.firstVice] {
            let name = widest(vice.name, .bodyL, .extrabold)
            #expect(name.1 <= width, "\(name.0) is \(name.1) pt")
            let description = widest(InlineMarkup.plain(vice.description), .bodyXS, nil)
            #expect(description.1 <= width, "\(description.0) is \(description.1) pt")
            let remedy = widest(InlineMarkup.plain(vice.remedy), .caption, .bold)
            #expect(remedy.1 <= remedyWidth, "\(remedy.0) is \(remedy.1) pt on a \(remedyWidth) pt line")
            if let gloss = vice.gloss {
                let word = widest(gloss, .caption, .semibold)
                #expect(word.1 <= width, "\(word.0) is \(word.1) pt")
            }
        }
        let size = LayoutMeasure.size(of: row(Samples.longestVice), width: width, textSize: textSize)
        #expect(size.width <= width + 0.5, "\(size.width) pt on a \(width) pt line")
    }

    @Test("a row in a list has the list's inset: a vice and a virtue stack in one list with one rule")
    func mixesWithOtherRowsInOneList() {
        let width = Self.rowWidth(phone: 402)
        let vice = LayoutMeasure.size(of: row(Samples.secondVice), width: width).height
        let virtue = LayoutMeasure.size(
            of: VirtueCard(
                name: Samples.firstVirtue.name, gloss: Samples.firstVirtue.gloss,
                description: Samples.firstVirtue.description
            ), width: width
        ).height
        let both = BorderedList(inset: BorderedListInset.heart) {
            row(Samples.secondVice)
            VirtueCard(
                name: Samples.firstVirtue.name, gloss: Samples.firstVirtue.gloss,
                description: Samples.firstVirtue.description
            )
        }
        let size = LayoutMeasure.size(of: both, width: 402 - 40)
        #expect(abs(size.height - (vice + virtue + UsoolDivider.thickness)) < 1)
    }
}
