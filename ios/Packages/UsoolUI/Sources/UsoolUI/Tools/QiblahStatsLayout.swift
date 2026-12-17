import SwiftUI

/// Marks a child of `QiblahStatsLayout` as the hidden probe of a cell: the cell's words, one to a line, so the
/// layout can measure the widest word that must not break. A probe takes no room and draws nothing.
struct QiblahStatsProbeKey: LayoutValueKey {
    static let defaultValue = false
}

/// Equal-width columns, like the prototype's `grid-template-columns: repeat(3, minmax(0, 1fr))`: each cell gets the
/// same share of the width and all are as tall as the tallest, and text wraps inside its cell as in the frame.
///
/// The children come in two kinds, told apart by `QiblahStatsProbeKey`: the cells, then one probe per cell. The strip
/// stacks (one cell under another, each the full width) only when the widest word in some cell, plus the cell's inset,
/// is wider than the cell's share, or when `alwaysStacked`. A place name of several short words wraps inside its cell;
/// a single long word would be broken in the middle, so there the cells stack instead. (`Text` breaks inside a word
/// when it must, so the width of the longest word cannot be read from the cell itself.)
struct QiblahStatsLayout: Layout {
    let spacing: CGFloat
    let cellInset: CGFloat
    let alwaysStacked: Bool

    private func cells(_ subviews: Subviews) -> [LayoutSubview] {
        subviews.filter { !$0[QiblahStatsProbeKey.self] }
    }

    private func probes(_ subviews: Subviews) -> [LayoutSubview] {
        subviews.filter { $0[QiblahStatsProbeKey.self] }
    }

    private func columnWidth(in width: CGFloat, count: Int) -> CGFloat {
        max((width - spacing * CGFloat(count - 1)) / CGFloat(count), 0)
    }

    private func isStacked(width: CGFloat, subviews: Subviews) -> Bool {
        if alwaysStacked { return true }
        let column = columnWidth(in: width, count: cells(subviews).count)
        return probes(subviews).contains { $0.sizeThatFits(.unspecified).width + 2 * cellInset > column + 0.5 }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let cells = cells(subviews)
        guard !cells.isEmpty else { return .zero }
        let count = cells.count
        guard let width = proposal.width else {
            // No width offered: the widest cell's ideal width, once for each cell, side by side.
            let ideal = cells.map { $0.sizeThatFits(.unspecified) }
            let gaps = spacing * CGFloat(count - 1)
            return CGSize(
                width: (ideal.map(\.width).max() ?? 0) * CGFloat(count) + gaps, height: ideal.map(\.height).max() ?? 0
            )
        }
        if isStacked(width: width, subviews: subviews) {
            let heights = cells.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
            return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(count - 1))
        }
        let column = columnWidth(in: width, count: count)
        let height = cells.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cells = cells(subviews)
        for probe in probes(subviews) {
            probe.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(width: 0, height: 0))
        }
        guard !cells.isEmpty else { return }
        if isStacked(width: bounds.width, subviews: subviews) {
            var top = bounds.minY
            for cell in cells {
                let height = cell.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
                cell.place(
                    at: CGPoint(x: bounds.minX, y: top), anchor: .topLeading,
                    proposal: ProposedViewSize(width: bounds.width, height: height)
                )
                top += height + spacing
            }
            return
        }
        let column = columnWidth(in: bounds.width, count: cells.count)
        for (index, cell) in cells.enumerated() {
            cell.place(
                at: CGPoint(x: bounds.minX + CGFloat(index) * (column + spacing), y: bounds.minY),
                anchor: .topLeading, proposal: ProposedViewSize(width: column, height: bounds.height)
            )
        }
    }
}
