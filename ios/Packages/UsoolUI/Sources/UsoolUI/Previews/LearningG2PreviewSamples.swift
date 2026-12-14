#if DEBUG
import SwiftUI
import UsoolDesign

extension ContinueCard {
    static let sampleKicker = "Continue · Stage 3 Worship"
    static let sampleTitle = "Wudu: the ritual washing"
    static let sampleMeta = "Lesson 3 of 13 · 9 steps · about 6 min"

    /// The Today screen's example (prototype Home).
    static func sample(essentialLabel: String? = "Essential", progress: Double) -> ContinueCard {
        ContinueCard(
            kicker: sampleKicker, essentialLabel: essentialLabel, title: sampleTitle, meta: sampleMeta,
            progress: progress, action: {}
        )
    }
}

extension DimensionCard {
    /// The prototype's example values (illustrative, PRD §5.4).
    struct Sample {
        let name: String
        let sub: String
        let progress: Double
    }

    static let samples: [Sample] = [
        Sample(name: "Islam", sub: "Practice", progress: 0.30),
        Sample(name: "Iman", sub: "Faith", progress: 0.55),
        Sample(name: "Ihsan", sub: "Refinement", progress: 0.10),
    ]
}

/// The three dimensions as a screen lays them out: three equal columns while the widest word fits in one, stacked as
/// soon as it would not. On a 375 pt phone a word breaks from the xxLarge text size, on 402 pt from xxxLarge, both
/// before the accessibility sizes, so the row cannot wait for `isAccessibilitySize` (G3 builds Today with this rule).
/// `ViewThatFits` is not enough: it compares ideal widths, but the columns are equal, so the widest card decides.
struct DimensionCardRowSample<Card: View>: View {
    let card: (DimensionCard.Sample) -> Card

    var body: some View {
        DimensionRowLayout(spacing: UsoolSpace.scale[5]) {
            ForEach(DimensionCard.samples, id: \.name) { card($0) }
        }
    }
}

private struct DimensionRowLayout: Layout {
    let spacing: CGFloat

    private func isRow(_ subviews: Subviews, width: CGFloat?) -> Bool {
        guard let width else { return true }
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let count = CGFloat(subviews.count)
        return widest * count + spacing * (count - 1) <= width
    }

    private func column(_ subviews: Subviews, width: CGFloat) -> CGFloat {
        (width - spacing * CGFloat(subviews.count - 1)) / CGFloat(subviews.count)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        if isRow(subviews, width: proposal.width) {
            let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
            let count = CGFloat(subviews.count)
            let width = proposal.width ?? widest * count + spacing * (count - 1)
            let each = column(subviews, width: width)
            let height = subviews.map { $0.sizeThatFits(ProposedViewSize(width: each, height: nil)).height }.max() ?? 0
            return CGSize(width: width, height: height)
        }
        let width = proposal.width ?? 0
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(subviews.count - 1))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        if isRow(subviews, width: bounds.width) {
            let each = column(subviews, width: bounds.width)
            var left = bounds.minX
            for subview in subviews {
                subview.place(
                    at: CGPoint(x: left, y: bounds.minY), anchor: .topLeading,
                    proposal: ProposedViewSize(width: each, height: nil)
                )
                left += each + spacing
            }
        } else {
            var top = bounds.minY
            for subview in subviews {
                let height = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
                subview.place(
                    at: CGPoint(x: bounds.minX, y: top), anchor: .topLeading,
                    proposal: ProposedViewSize(width: bounds.width, height: height)
                )
                top += height + spacing
            }
        }
    }
}

/// The Daily remembrance row as Today composes it from `Card(.tintGold)`: text and counter side by side, 12 pt apart
/// (`Home.dc.html:88`); at accessibility sizes the counter drops under the text (03 §8). The screen owns this layout.
struct DailyRemembranceCardSample<Counter: View>: View {
    let counter: Counter
    @Environment(\.dynamicTypeSize) private var typeSize

    init(@ViewBuilder counter: () -> Counter) {
        self.counter = counter()
    }

    var body: some View {
        Card(.tintGold) {
            let texts = VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                UsoolText(verbatim: DhikrCounter.sampleKicker, style: .kicker, color: UsoolColor.Gold.s700)
                // Home.dc.html:91 declares line-height 1.4 on this line.
                UsoolText(
                    verbatim: DhikrCounter.sampleLine, style: .bodyXS, weight: .semibold, lineHeight: .declared
                )
            }
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                    texts
                    counter
                }
            } else {
                HStack(spacing: UsoolSpace.scale[6]) {
                    texts.frame(maxWidth: .infinity, alignment: .leading)
                    counter
                }
            }
        }
    }
}
#endif
