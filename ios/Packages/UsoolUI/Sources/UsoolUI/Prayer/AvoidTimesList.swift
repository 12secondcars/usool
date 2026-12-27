import SwiftUI
import UsoolDesign

/// "Times to avoid voluntary prayer": a title and the spans it is given, each a label and a time span ("Sunrise,
/// 7:29–7:44"). The list renders exactly the spans it is given, however many (none draws nothing at all); nothing
/// here knows there are three, or what they mean. Every word and every time is an input (the spans come from the
/// prayer-times service, the words from the content), and the list says nothing about any school.
///
/// VoiceOver: the title is a heading and each span is one element, the label then the caller's spoken span
/// ("Sunrise, 7:29–7:44"), so a label is never separated from its span. Spans sit in equal columns while they all
/// fit side by side and stack, one per line, when they do not (large text, a narrow phone).
public struct AvoidTimesList: View {
    /// One span: its label and the time span as shown, and what VoiceOver says for the span.
    public struct Item: Equatable, Sendable {
        public let label: String
        public let span: String
        public let spokenSpan: String

        /// - Parameters:
        ///   - span: the time span as printed, for example "7:29–7:44".
        ///   - spokenSpan: what VoiceOver says for it; required, because the wording is the caller's (and is still
        ///     to be approved), so the list never guesses how a span is spoken.
        public init(label: String, span: String, spokenSpan: String) {
            self.label = label
            self.span = span
            self.spokenSpan = spokenSpan
        }
    }

    static var variant: CardVariant { .tintGold }

    private let title: String
    private let items: [Item]

    /// - Parameters:
    ///   - title: the heading, from the content.
    ///   - items: the spans to show, in order.
    public init(title: String, items: [Item]) {
        self.title = title
        self.items = items
    }

    var rowViews: [AvoidTimeRow] {
        items.map { AvoidTimeRow(label: $0.label, span: $0.span, spokenSpan: $0.spokenSpan) }
    }

    var titleText: some View {
        UsoolText(verbatim: title, style: .bodyS, weight: .extrabold, color: UsoolColor.Gold.s900)
            .accessibilityAddTraits(.isHeader)
    }

    /// The spans, in equal columns while they all fit side by side and one per line when they do not. One layout
    /// decides, so the rows are the same views at every size: a switch between two view trees (`ViewThatFits`) made
    /// the accessibility audit lose the rows when the text size changed.
    var columnsRow: some View {
        AvoidColumnsLayout(
            spacing: UsoolSpace.scale[4], rowSpacing: CardMetrics.rowSpacing(compact: true)
        ) {
            ForEach(Array(rowViews.enumerated()), id: \.offset) { $0.element }
        }
    }

    public var body: some View {
        // No spans, nothing to say: the card and its title are not drawn.
        if !items.isEmpty {
            Card(Self.variant, compact: true) {
                titleText
                columnsRow
            }
        }
    }
}

/// One span of the list: its label over its time span.
struct AvoidTimeRow: View {
    let label: String
    let span: String
    let spokenSpan: String

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: label, style: .micro, weight: .bold, color: UsoolColor.Gold.s700)
            // The time span keeps its natural width; the label does not, so a long one wraps inside the line.
            UsoolText(verbatim: span, style: .caption, weight: .bold, color: UsoolColor.Gold.s900)
                .fixedSize(horizontal: true, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(label), \(spokenSpan)"))
    }
}

/// Equal columns, left-aligned, as wide as the widest span needs and spread over the room there is. When the columns
/// at the widest span's width do not fit the width offered, the spans stack, one per line, each at its own width.
struct AvoidColumnsLayout: Layout {
    let spacing: CGFloat
    let rowSpacing: CGFloat

    /// The widest span at its own ideal width. It does not depend on the width offered, so it is measured once for the
    /// subviews, not again in each of `isColumns`, `columnWidth` and `needed`, on every pass.
    struct Cache {
        var widest: CGFloat
    }

    func makeCache(subviews: Subviews) -> Cache {
        Cache(widest: subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0)
    }

    private func needed(_ subviews: Subviews, cache: Cache) -> CGFloat {
        cache.widest * CGFloat(subviews.count) + spacing * CGFloat(subviews.count - 1)
    }

    /// Whether the columns fit `width`; with no width offered they do (the ideal size is the columns).
    private func isColumns(_ subviews: Subviews, width: CGFloat?, cache: Cache) -> Bool {
        guard let width, width.isFinite else { return true }
        return needed(subviews, cache: cache) <= width
    }

    private func columnWidth(_ subviews: Subviews, room: CGFloat?, cache: Cache) -> CGFloat {
        guard let room, room.isFinite, !subviews.isEmpty else { return cache.widest }
        let share = (room - spacing * CGFloat(subviews.count - 1)) / CGFloat(subviews.count)
        return max(cache.widest, share)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        if isColumns(subviews, width: proposal.width, cache: cache) {
            let column = columnWidth(subviews, room: proposal.width, cache: cache)
            let fit = ProposedViewSize(width: column, height: nil)
            let height = subviews.map { $0.sizeThatFits(fit).height }.max() ?? 0
            return CGSize(
                width: column * CGFloat(subviews.count) + spacing * CGFloat(subviews.count - 1), height: height
            )
        }
        let line = ProposedViewSize(width: proposal.width, height: nil)
        let sizes = subviews.map { $0.sizeThatFits(line) }
        return CGSize(
            width: sizes.map(\.width).max() ?? 0,
            height: sizes.map(\.height).reduce(0, +) + rowSpacing * CGFloat(subviews.count - 1)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        if isColumns(subviews, width: bounds.width, cache: cache) {
            let column = columnWidth(subviews, room: bounds.width, cache: cache)
            for (index, subview) in subviews.enumerated() {
                subview.place(
                    at: CGPoint(x: bounds.minX + CGFloat(index) * (column + spacing), y: bounds.minY),
                    anchor: .topLeading, proposal: ProposedViewSize(width: column, height: nil)
                )
            }
            return
        }
        var top = bounds.minY
        for subview in subviews {
            let line = ProposedViewSize(width: bounds.width, height: nil)
            subview.place(at: CGPoint(x: bounds.minX, y: top), anchor: .topLeading, proposal: line)
            top += subview.sizeThatFits(line).height + rowSpacing
        }
    }
}

#if DEBUG
private extension AvoidTimesList {
    static func sample(count: Int = 3) -> AvoidTimesList {
        AvoidTimesList(
            title: PreviewSamples.avoidTitle,
            items: (0..<count).map {
                .init(
                    label: PreviewSamples.avoidLabels[$0 % 3], span: PreviewSamples.avoidSpans[$0 % 3],
                    spokenSpan: PreviewSamples.avoidSpokenSpans[$0 % 3]
                )
            }
        )
    }
}

#Preview("Three spans") {
    AvoidTimesList.sample().padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("One span") {
    AvoidTimesList.sample(count: 1).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Four spans") {
    AvoidTimesList.sample(count: 4).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView { AvoidTimesList.sample().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { AvoidTimesList.sample().padding(20) }
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility5)
}
#endif
