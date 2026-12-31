import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-78. The page's accessibility tree does not hold everything that is drawn: a hairline divider and a progress
/// bar are in the tree the audit reads and not in the one the page reads. A part that started in the middle of a gap
/// began inside a divider, and the audit judged it against the navigation bar's pixels (DataTable at AX5). So the
/// page finds the gaps from what is painted.
@Suite("AuditPaintScan")
struct AuditPaintScanTests {
    /// One flag per point: painted or blank.
    private func rows(_ painted: [(Int, Int)], count: Int) -> [Bool] {
        var rows = [Bool](repeating: false, count: count)
        for (first, last) in painted { for row in first..<last { rows[row] = true } }
        return rows
    }

    @Test func paintedRowsBecomeBands() {
        let bands = AuditPaintScan.bands(painted: rows([(10, 20), (40, 50)], count: 60), pointsPerRow: 1, joinGap: 2)
        #expect(bands == [AuditPartPlan.Span(top: 10, bottom: 20), AuditPartPlan.Span(top: 40, bottom: 50)])
    }

    @Test func aGapNarrowerThanTheJoinGapDoesNotSplitABand() {
        // The blank line between two lines of one paragraph.
        let bands = AuditPaintScan.bands(painted: rows([(10, 20), (21, 30)], count: 40), pointsPerRow: 1, joinGap: 2)
        #expect(bands == [AuditPartPlan.Span(top: 10, bottom: 30)])
    }

    @Test func rowsAreScaledToPoints() {
        // Captured at 2 rows to the point.
        let bands = AuditPaintScan.bands(painted: rows([(20, 40)], count: 100), pointsPerRow: 0.5, joinGap: 2)
        #expect(bands == [AuditPartPlan.Span(top: 10, bottom: 20)])
    }

    @Test func aBandOpenAtTheEndIsClosed() {
        let bands = AuditPaintScan.bands(painted: rows([(50, 60)], count: 60), pointsPerRow: 1, joinGap: 2)
        #expect(bands == [AuditPartPlan.Span(top: 50, bottom: 60)])
    }

    @Test func aBlankImageHasNoBands() {
        #expect(AuditPaintScan.bands(painted: [Bool](repeating: false, count: 50), pointsPerRow: 1, joinGap: 2).isEmpty)
    }

    @Test func aRowIsPaintedWhenAnyPixelDiffersFromTheFirst() {
        let blank: [UInt8] = [250, 248, 243, 255, 250, 248, 243, 255, 250, 248, 243, 255]
        var ink = blank
        ink[8] = 120
        #expect(!AuditPaintScan.isPainted(row: blank, tolerance: 3))
        #expect(AuditPaintScan.isPainted(row: ink, tolerance: 3))
        // Rendering noise of a level or two is not ink.
        var noise = blank
        noise[8] = 252
        #expect(!AuditPaintScan.isPainted(row: noise, tolerance: 3))
    }

    @Test func noPartStartsInTheDividerBetweenTwoRows() {
        // DataTable section 1 at AX5: two rows of 413 pt with a 1 pt divider in the 25 pt gap between them. The
        // plan began part 2 at 465.5, inside the divider. With the divider painted it is a band of its own.
        let bands = [
            AuditPartPlan.Span(top: 40, bottom: 453), AuditPartPlan.Span(top: 465, bottom: 466),
            AuditPartPlan.Span(top: 478, bottom: 891),
        ]
        let plan = AuditPartPlan.tops(elements: bands, height: 883 + 379, viewport: 758)
        #expect(plan.count == 2)
        for top in plan.dropFirst() {
            #expect(bands.allSatisfy { !($0.top - 0.5 < top && top < $0.bottom + 0.5) })
        }
    }

    @Test @MainActor func theSideMarginClearsTheBorderOfTheCardInsideTourOverlay() {
        // TourOverlay at AX5, section 4: the finish stop's start list sits in a bordered card 20 pt inside the
        // overlay, which is 20 pt inside the page. That border is painted on every row of the list, so a margin
        // narrower than 40 pt read the whole list as one band with no gap, and part 2 began in the middle of the
        // first lesson's 248 pt button. The audit never finished that part ("Audit failed to complete in time").
        let borderX = AuditSectionsPage<EmptyView>.contentPadding + TourOverlay<EmptyView>.horizontalPadding
        #expect(AuditPaintScan.sideMargin > borderX)
    }
}
