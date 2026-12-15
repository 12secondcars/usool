import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("VirtueCard")
struct VirtueCardTests {
    private typealias Samples = PreviewSamples

    private func row(_ virtue: PreviewVirtue) -> VirtueCard {
        VirtueCard(name: virtue.name, gloss: virtue.gloss, description: virtue.description)
    }

    /// First two virtues (the first has an inline bold run) and the one with the longest name (two terms).
    private var sampled: [PreviewVirtue] { [Samples.firstVirtue, Samples.secondVirtue, Samples.longestNameVirtue] }

    private func list(_ virtues: [PreviewVirtue]) -> some View {
        BorderedList(inset: BorderedListInset.heart) {
            ForEach(Array(virtues.enumerated()), id: \.offset) { row($0.element) }
        }
    }

    private let sizes: [SnapshotTextSize] = [.standard, .ax3, .ax5]
    private let phones: [SnapshotDevice] = [.iPhone17, .iPhoneSE]

    /// The width the rows have inside the list on a phone: 20 pt of screen margin each side, then the list's padding.
    private static func rowWidth(phone: CGFloat) -> CGFloat { phone - 2 * 20 - 2 * BorderedListInset.heart }

    // MARK: Snapshots

    @Test func listOfThree() {
        // Three rows at AX5 are taller than the renderer can draw; the AX5 pictures are the single rows below.
        assertSnapshot(
            of: list(sampled).padding(20), name: "virtues_list", sizes: [.standard, .ax3], devices: phones
        )
    }

    @Test func longestNameWithTwoTerms() {
        assertSnapshot(
            of: list([Samples.longestNameVirtue]).padding(20), name: "virtues_longname", sizes: sizes,
            devices: phones
        )
    }

    @Test func oneRowAlone() {
        assertSnapshot(
            of: list([Samples.secondVirtue]).padding(20), name: "virtues_one", sizes: sizes, devices: phones
        )
    }

    @Test func longestDescription() {
        assertSnapshot(
            of: list([Samples.longestVirtue]).padding(20), name: "virtues_longest", sizes: sizes, devices: phones
        )
    }

    // MARK: Every word is an input

    @Test("G2-14 every word is an input: other words show and are said, and the samples are gone")
    func everythingIsAnInput() {
        let other = VirtueCard(name: "N", gloss: "G", description: "D")
        let labels = ViewReflection.attachments(in: other).flatMap(\.labels)
        #expect(labels == ["N, G"])
        let shown = ViewReflection.texts(in: other).map(\.string)
        #expect(!shown.contains(Samples.firstVirtue.name))
        let sample = row(Samples.secondVirtue)
        #expect(ViewReflection.attachments(in: sample).flatMap(\.labels) == [
            "\(Samples.secondVirtue.name), \(Samples.secondVirtue.gloss ?? "")",
        ])
    }

    @Test("G2-14 the gloss is optional: without one the name is said alone, and no separator is drawn")
    func glossIsOptional() {
        let plain = VirtueCard(name: "N", description: "D")
        #expect(ViewReflection.attachments(in: plain).flatMap(\.labels) == ["N"])
        #expect(HeartEntryTitle.spokenLabel(name: "N", gloss: nil) == "N")
        #expect(HeartEntryTitle.spokenLabel(name: "N", gloss: "G") == "N, G")
        let drawn = ViewReflection.values(of: TwoStyleTitle.self, in: plain)
        #expect(drawn.isEmpty)
        // Positive control: with a gloss the two-style title is there.
        #expect(!ViewReflection.values(of: TwoStyleTitle.self, in: VirtueCard(name: "N", gloss: "G", description: "D"))
            .isEmpty)
    }

    @Test("G2-43 the dot before the gloss is joined to the name by a no-break space, so a line never starts with it")
    func noLineStartsWithTheDot() {
        func secondRun(of view: some View) -> String? {
            let title = ViewReflection.values(of: TwoStyleTitle.self, in: view).first
            let run = title.flatMap { Mirror(reflecting: $0).children.first { $0.label == "second" }?.value }
            return (run as? TwoStyleTitle.Run)?.text
        }
        let gloss = Samples.secondVirtue.gloss ?? ""
        let drawn = secondRun(of: HeartEntryTitle(name: Samples.secondVirtue.name, gloss: gloss))
        #expect(drawn == "\u{00A0}· \(gloss)")
        // A real control: a plain space before the dot is not what is drawn (it would break there).
        #expect(drawn != " · \(gloss)")
        #expect(drawn?.unicodeScalars.first?.value == 0x00A0)
        // What VoiceOver says is unchanged: the name, a comma and the term.
        let said = ViewReflection.attachments(in: HeartEntryTitle(name: "N", gloss: gloss)).flatMap(\.labels)
        #expect(said == ["N, \(gloss)"])
    }

    // MARK: What VoiceOver says

    @Test("A11Y-3 the name is a heading (so the rotor can jump between entries) and the description is not")
    func nameIsAHeading() {
        let all = ViewReflection.attachments(in: row(Samples.secondVirtue))
        #expect(all.filter { $0.has(.isHeader) }.count == 1)
        #expect(all.first { $0.has(.isHeader) }?.labels.first?.hasPrefix(Samples.secondVirtue.name) == true)
        // Positive control: the reader sees a header when there is one, and none on plain text.
        #expect(ViewReflection.attachments(in: Text(verbatim: "x").accessibilityAddTraits(.isHeader)).count == 1)
        #expect(ViewReflection.attachments(in: Text(verbatim: "x")).isEmpty)
    }

    @Test("A11Y-3 the description is reached by VoiceOver: it is not hidden")
    func descriptionIsReachable() {
        let texts = ViewReflection.texts(in: row(Samples.secondVirtue))
        #expect(!texts.isEmpty)
        #expect(texts.allSatisfy { !$0.hiddenFromVoiceOver })
    }

    @Test("A11Y-3 the card is not a button: nothing to tap, no pressed state, no focus ring")
    func notInteractive() {
        func buttons(in view: some View) -> Int {
            var count = 0
            ViewReflection.walk(view, hidden: false) { node, _ in
                if String(describing: type(of: node)).hasPrefix("Button<") { count += 1 }
            }
            return count
        }
        #expect(buttons(in: row(Samples.firstVirtue)) == 0)
        // Positive control: the walk does find a button when there is one.
        #expect(buttons(in: Button(action: {}, label: { Text(verbatim: "x") })) == 1)
    }

    // MARK: Layout

    @Test("the row has 12 pt above and below and 6 pt between the name and the description (tokens)")
    func spacingTokens() {
        #expect(VirtueCard.verticalPadding == UsoolSpace.scale[6])
        #expect(VirtueCard.spacing == UsoolSpace.scale[3])
        for textSize in [DynamicTypeSize.large, .accessibility3] {
            let width = Self.rowWidth(phone: 402)
            let virtue = Samples.secondVirtue
            let title = LayoutMeasure.size(of: HeartEntryTitle(name: virtue.name, gloss: virtue.gloss), width: width,
                                           textSize: textSize).height
            let body = LayoutMeasure.size(
                of: RichText(virtue.description, style: .bodyXS), width: width, textSize: textSize
            ).height
            let size = LayoutMeasure.size(of: row(virtue), width: width, textSize: textSize)
            let expected = 2 * VirtueCard.verticalPadding + title + VirtueCard.spacing + body
            #expect(abs(size.height - expected) < 1, "\(textSize): \(size.height) vs \(expected)")
        }
    }

    @Test("A11Y-5 at AX5 on 375 pt no Latin word breaks mid-word: the longest name and description fit whole")
    func noWordBreaksMidWordAtAX5() {
        let textSize = DynamicTypeSize.accessibility5
        let width = Self.rowWidth(phone: 375)
        func widest(_ text: String, _ style: UsoolFont.Style, _ weight: UsoolFonts.SansWeight?) -> (String, CGFloat) {
            text.split(separator: " ").map(String.init).map { word in
                (word, LayoutMeasure.size(of: UsoolText(verbatim: word, style: style, weight: weight), width: nil,
                                          textSize: textSize).width)
            }.max { $0.1 < $1.1 } ?? ("", 0)
        }
        for virtue in [Samples.longestNameVirtue, Samples.longestVirtue, Samples.firstVirtue] {
            let name = widest(virtue.name, .bodyL, .extrabold)
            #expect(name.1 <= width, "\(name.0) is \(name.1) pt on a \(width) pt line")
            let description = widest(InlineMarkup.plain(virtue.description), .bodyXS, nil)
            #expect(description.1 <= width, "\(description.0) is \(description.1) pt on a \(width) pt line")
            if let gloss = virtue.gloss {
                let word = widest(gloss, .caption, .semibold)
                #expect(word.1 <= width, "\(word.0) is \(word.1) pt on a \(width) pt line")
            }
        }
        // The row is as wide as the line and no wider: the text wrapped inside it.
        let size = LayoutMeasure.size(of: row(Samples.longestNameVirtue), width: width, textSize: textSize)
        #expect(size.width <= width + 0.5, "\(size.width) pt on a \(width) pt line")
    }

    // MARK: The list the rows sit in (the frame draws one bordered container with dividers)

    @Test("the rows sit in one list: a divider between rows and none after the last, so n rows are n-1 rules tall")
    func dividersBetweenRows() {
        let width = Self.rowWidth(phone: 402)
        let inner = 402 - 2 * 20
        for count in 1...3 {
            let virtues = Array(sampled.prefix(count))
            let rows = virtues.map { LayoutMeasure.size(of: row($0), width: width).height }
            let size = LayoutMeasure.size(of: list(virtues), width: CGFloat(inner))
            let expected = rows.reduce(0, +) + CGFloat(count - 1) * UsoolDivider.thickness
            #expect(abs(size.height - expected) < 1, "\(count) rows: \(size.height) vs \(expected)")
        }
    }

    @Test("the list is inset 16 pt at the sides and draws the standard card's surface, border and radius")
    func listChrome() {
        #expect(BorderedListInset.heart == UsoolSpace.scale[8])
        #expect(BorderedList<EmptyView>.cornerRadius == CardVariant.standard.cornerRadius)
        #expect(BorderedList<EmptyView>.cornerRadius == UsoolRadius.xl)
        #expect(CardVariant.standard.borderColor == UsoolColor.Border.default)
        #expect(CardVariant.standard.fill == UsoolColor.Surface.card)
        // The rows take the width inside the inset: a row's height at that width is what the list gives it.
        let rowHeight = LayoutMeasure.size(of: row(Samples.secondVirtue), width: Self.rowWidth(phone: 375)).height
        let listHeight = LayoutMeasure.size(of: list([Samples.secondVirtue]), width: 375 - 40).height
        #expect(abs(rowHeight - listHeight) < 1)
    }
}
