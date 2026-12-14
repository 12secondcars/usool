import SwiftUI
import UsoolDesign

/// "If fasting today": when suhur ends, when iftar is, how long the fast is, and a note. Every word and every time
/// is an input, already formatted for the user's region and language, and the card computes nothing about fasting
/// (the times come from the prayer-times service, the note from the content).
///
/// VoiceOver: one stop per line of information, chosen on purpose. The kicker is a heading; each of the three rows
/// is one element, "Suhur ends, 6:04 AM", so a label is never separated from its time; the note is read as printed.
/// That is five stops, which is how the card reads on the page.
///
/// Layout: the card decides once for all three rows. From the first accessibility size every row is stacked (label
/// over time, 03 section 8). Below that the rows are side by side only if every one of them fits, otherwise every row
/// is stacked, so the rows never mix. A formatted time (it holds a narrow no-break space before AM or PM) keeps its
/// natural width.
public struct FastingCard: View {
    /// One row: its label and the time or length beside it, both as shown.
    public struct Line: Equatable, Sendable {
        public let label: String
        public let value: String

        public init(label: String, value: String) {
            self.label = label
            self.value = value
        }
    }

    private let title: String
    private let suhurEnds: Line
    private let iftar: Line
    private let length: Line
    private let note: String

    /// - Parameters:
    ///   - title: the heading, for example "If fasting today".
    ///   - suhurEnds: its label and the time suhur ends.
    ///   - iftar: its label and the time of iftar.
    ///   - length: its label and the length of the fast.
    ///   - note: the line under the rows, from the content.
    public init(title: String, suhurEnds: Line, iftar: Line, length: Line, note: String) {
        self.title = title
        self.suhurEnds = suhurEnds
        self.iftar = iftar
        self.length = length
        self.note = note
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The three rows, all in the one layout.
    func rowViews(_ layout: FastingRow.Layout = .sideBySide) -> [FastingRow] {
        [suhurEnds, iftar, length].map { FastingRow(label: $0.label, value: $0.value, layout: layout) }
    }

    /// Whether the card may try side by side at all: never at an accessibility size.
    static func triesSideBySide(_ size: DynamicTypeSize) -> Bool { !size.isAccessibilitySize }

    private func rows(_ layout: FastingRow.Layout) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            ForEach(Array(rowViews(layout).enumerated()), id: \.offset) { $0.element }
        }
    }

    @ViewBuilder private var allRows: some View {
        if Self.triesSideBySide(dynamicTypeSize) {
            // The first option that fits wins, and it holds every row: all side by side, or all stacked.
            ViewThatFits(in: .horizontal) {
                rows(.sideBySide)
                rows(.stacked)
            }
        } else {
            rows(.stacked)
        }
    }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                UsoolText(verbatim: title, style: .kicker, color: UsoolColor.Green.s700)
                    .accessibilityAddTraits(.isHeader)
                allRows
                UsoolText(verbatim: note, style: .micro, weight: .regular, color: UsoolColor.Text.muted)
            }
        }
    }
}

/// One line of the fasting card: a label and its value.
struct FastingRow: View {
    /// How the row is drawn; the card chooses it for all rows at once.
    enum Layout { case sideBySide, stacked }

    let label: String
    let value: String
    let layout: Layout

    /// The least space between a label and its value on one line; a row needs it for the card to try side by side.
    static var minimumGap: CGFloat { UsoolSpace.scale[3] }
    static var stackedSpacing: CGFloat { UsoolSpace.scale[1] }

    var labelText: some View {
        UsoolText(verbatim: label, style: .caption, weight: .regular, color: UsoolColor.Text.muted)
    }

    var valueText: some View {
        UsoolText(verbatim: value, style: .caption, weight: .bold, color: UsoolColor.Text.primary)
            .fixedSize(horizontal: true, vertical: true)
    }

    @ViewBuilder private var content: some View {
        switch layout {
        case .sideBySide:
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                labelText.fixedSize(horizontal: true, vertical: true)
                Spacer(minLength: Self.minimumGap)
                valueText
            }
        case .stacked:
            VStack(alignment: .leading, spacing: Self.stackedSpacing) {
                labelText
                valueText
            }
        }
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(label), \(value)"))
    }
}

#if DEBUG
private extension FastingCard {
    static var sample: FastingCard {
        FastingCard(
            title: PreviewSamples.fastingTitle,
            suhurEnds: .init(label: PreviewSamples.fastingSuhurLabel, value: PreviewSamples.fastingSuhur),
            iftar: .init(label: PreviewSamples.fastingIftarLabel, value: PreviewSamples.fastingIftar),
            length: .init(label: PreviewSamples.fastingLengthLabel, value: PreviewSamples.fastingLength),
            note: PreviewSamples.fastingNote
        )
    }
}

#Preview("Default") {
    FastingCard.sample.padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Half width, beside the qiblah card") {
    FastingCard.sample.frame(width: 162).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView { FastingCard.sample.padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { FastingCard.sample.padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
