import SwiftUI
import UsoolDesign

/// Lays out Today's dimension cards: three equal columns while the widest word fits in one, stacked as soon as it
/// would not. On a 375 pt phone a word breaks from the xxLarge text size, on 402 pt from xxxLarge, both before the
/// accessibility sizes, so the row cannot wait for `isAccessibilitySize`.
///
/// The cards come in as the caller's content (`DimensionCard`s), so the row holds no names, no progress and no
/// action. `ViewThatFits` is not enough: it compares ideal widths, but the columns are equal, so the widest card
/// decides. One decision for the whole row, so the cards never lay out differently from each other.
public struct DimensionCardRow<Cards: View>: View {
    private let cards: Cards

    public init(@ViewBuilder cards: () -> Cards) {
        self.cards = cards()
    }

    public var body: some View {
        DimensionCardRowLayout(spacing: UsoolSpace.scale[5]) { cards }
    }
}

struct DimensionCardRowLayout: Layout {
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

#if DEBUG
#Preview("Three across") {
    DimensionCardRow {
        ForEach(DimensionCard.samples, id: \.name) { item in
            DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
        }
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("xxxLarge, stacks") {
    DimensionCardRow {
        ForEach(DimensionCard.samples, id: \.name) { item in
            DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
        }
    }
    .padding(22)
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.xxxLarge)
}

#Preview("AX3, stacked") {
    ScrollView {
        DimensionCardRow {
            ForEach(DimensionCard.samples, id: \.name) { item in
                DimensionCard(name: item.name, subLabel: item.sub, progress: item.progress, action: {})
            }
        }
        .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
