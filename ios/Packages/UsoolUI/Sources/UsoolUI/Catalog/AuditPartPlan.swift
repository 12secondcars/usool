#if DEBUG
import SwiftUI
import UsoolDesign

/// Where the parts of a section taller than the viewport start. Pure, so `AuditSectionsPageTests` can check it.
enum AuditPartPlan {
    /// An element's extent in the section's own coordinates.
    struct Span: Equatable {
        let top: CGFloat
        let bottom: CGFloat
    }

    /// The most a part may advance past the one before: the rest overlaps, so an element is whole in at least one
    /// part when it is shorter than the overlap.
    static let longestAdvance: CGFloat = 0.9
    /// The least a part is worth advancing; a gap closer than this is passed over.
    static let shortestAdvance: CGFloat = 0.3
    /// The advance when no gap is to be had (an element taller than the area).
    static let fallbackAdvance: CGFloat = 0.6
    /// The most room left above the element a part starts at, so it is not flush with the top edge.
    static let breathing: CGFloat = UsoolSpace.scale[11]

    /// The height of the thin row above the scroll view that keeps its frame below the navigation bar. The scroll
    /// view's top, where an offset puts the section's point, is this far below the top of the visible area.
    static let rowAboveViewport: CGFloat = 1

    /// The scroll offset that puts the point `top` of a section (as planned by `tops`) on the top edge of the
    /// visible area, not of the scroll view: the part's boundary lies on the edge, so the element above it is wholly
    /// above the area. Without the row's height the element above it kept its last point inside the area and the
    /// audit failed contrast on it with no element named (StageAccordion, G2-78). The first part is not moved, and no
    /// offset goes past the section's end.
    static func offset(forTop top: CGFloat, height: CGFloat, viewport: CGFloat) -> CGFloat {
        guard top > 0 else { return 0 }
        return min(top + rowAboveViewport, max(0, height - viewport))
    }

    /// The top of each part, in the section's coordinates, for a section of `height` shown in a viewport of
    /// `viewport`, where `height` includes the blank room the page adds below a section shown in parts. The first
    /// is 0. Every other lies in a gap between elements, as late as the advance allows, so no
    /// element is cut by the top edge; where there is no such gap (an element taller than the viewport) it advances by
    /// a fixed stride instead. The last part ends at or past the last element, and no part starts below `height -
    /// viewport`, so each fills the viewport with the section.
    ///
    /// A part that starts within `longestAdvance` of the viewport overlaps the one before. When no gap lies within
    /// that advance, a part may start at a later gap, as far down as the previous part's bottom edge, and then the
    /// two parts do not overlap at all. Nothing is lost: an overlap only helps an element that lies across a part's
    /// top edge, and no element lies across a gap. What starts between the previous part's top and the gap ends at
    /// or above the gap, so it is whole in the previous part, and what starts below the gap begins in the new part.
    /// (ViceCard at AX3: rows of 595 to 639 pt in a 717 pt viewport leave no gap within the longest advance.)
    static func tops(elements: [Span], height: CGFloat, viewport: CGFloat) -> [CGFloat] {
        guard height > viewport, viewport > 0 else { return [0] }
        let maxTop = height - viewport
        let end = elements.map(\.bottom).max() ?? height
        // Where a part may start, latest first. It does not depend on the part before, so it is worked out once.
        let gaps = elements.map(\.top).sorted(by: >).compactMap { gapStart(above: $0, in: elements) }
        var tops: [CGFloat] = [0]
        while let current = tops.last, current + viewport < end - 0.5, current < maxTop - 0.5 {
            // The latest gap within the longest advance; failing that, the earliest gap past it that the part still
            // holds everything above (no element is across a gap, so each one before it ends inside the part).
            let limit = min(current + viewport * longestAdvance, maxTop)
            let farLimit = min(current + viewport, maxTop)
            let candidate = gaps.first { $0 <= limit && $0 >= current + viewport * shortestAdvance }
                ?? gaps.last { $0 > limit && $0 <= farLimit }
            tops.append(candidate ?? min(current + viewport * fallbackAdvance, maxTop))
        }
        return tops
    }

    /// The groups a section is planned around: those that fit the viewport. XCUITest lists a group (a row marked
    /// `.contain`) as an element, and a part that begins inside one cut it as it cuts a tall element (ViceCard at
    /// AX3: part 3 began inside a 595 pt row and the audit never finished). A group taller than the viewport cannot
    /// be kept whole in any part, so planning around it would leave no gap at all.
    static func groupSpans(_ groups: [Span], viewport: CGFloat) -> [Span] {
        groups.filter { $0.bottom - $0.top <= viewport }
    }

    /// Where a part may start to begin at the element that starts at `top`: in the gap above it, `breathing` above
    /// it or halfway up the gap when that is less. `nil` when another element is across `top`.
    private static func gapStart(above top: CGFloat, in elements: [Span]) -> CGFloat? {
        if elements.contains(where: { $0.top < top - 0.5 && $0.bottom > top + 0.5 }) { return nil }
        let previousBottom = elements.map(\.bottom).filter { $0 <= top + 0.5 }.max() ?? 0
        let gap = max(0, top - previousBottom)
        let start = top - min(breathing, gap / 2)
        return elements.contains(where: { $0.top < start - 0.5 && $0.bottom > start + 0.5 }) ? nil : start
    }
}
#endif
