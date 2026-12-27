import XCTest

/// The audit harness's own arithmetic, checked with the numbers the AX5 runs produced.
final class CatalogAuditHarnessTests: XCTestCase {
    private let visible = CGRect(x: 0, y: 116, width: 402, height: 758)

    func testARowTouchingTheBottomEdgeNeedsADrag() {
        // catalog.PrayerStructureTable at AX5 in build/g222b-diag.xcresult: y 873.7, height 136, screen 874.
        let row = CGRect(x: 16, y: 873.7, width: 370, height: 136)
        XCTAssertGreaterThan(CatalogAuditGeometry.dragToReach(row: row, visible: visible), 0)
    }

    func testARowAboveTheTopOfTheAreaNeedsADragTheOtherWay() {
        let row = CGRect(x: 16, y: 60, width: 370, height: 83)
        XCTAssertLessThan(CatalogAuditGeometry.dragToReach(row: row, visible: visible), 0)
    }

    func testARowWhollyInsideNeedsNoDrag() {
        let row = CGRect(x: 16, y: 300, width: 370, height: 83)
        XCTAssertEqual(CatalogAuditGeometry.dragToReach(row: row, visible: visible), 0)
    }

    func testTheDragBringsTheRowToTheMiddle() {
        let row = CGRect(x: 16, y: 873.7, width: 370, height: 136)
        let drag = CatalogAuditGeometry.dragToReach(row: row, visible: visible)
        XCTAssertEqual(row.midY - drag, visible.midY, accuracy: 0.01)
    }

    func testASectionInPartsIsNotHeldToWhollyInside() throws {
        // AnswerOption section 2 at AX5: 752 pt tall, the area 758 pt, and the page says "part 1 of 2".
        let inParts = try XCTUnwrap(Position("Section 2 of 2, part 1 of 2"))
        XCTAssertFalse(CatalogAuditGeometry.mustBeWhollyInside(inParts))
        let whole = try XCTUnwrap(Position("Section 1 of 2"))
        XCTAssertTrue(CatalogAuditGeometry.mustBeWhollyInside(whole))
    }

    func testAMiddlePartMustFillTheArea() throws {
        let middle = try XCTUnwrap(Position("Section 2 of 3, part 1 of 3"))
        XCTAssertTrue(CatalogAuditGeometry.partIsShown(
            frame: CGRect(x: 0, y: 100, width: 402, height: 773), visible: visible, position: middle))
        XCTAssertFalse(CatalogAuditGeometry.partIsShown(
            frame: CGRect(x: 0, y: -260, width: 402, height: 773), visible: visible, position: middle))
    }

    func testTheLastPartMustShowTheSectionsWholeEnd() throws {
        // SchoolDiffCard section 2 at AX5: the frame ends at 512, blank room below it.
        let last = try XCTUnwrap(Position("Section 2 of 3, part 3 of 3"))
        XCTAssertTrue(CatalogAuditGeometry.partIsShown(
            frame: CGRect(x: 0, y: -260.7, width: 402, height: 773), visible: visible, position: last))
        // A last part that still has the end of the section below the area has not arrived.
        XCTAssertFalse(CatalogAuditGeometry.partIsShown(
            frame: CGRect(x: 0, y: 300, width: 402, height: 773), visible: visible, position: last))
        // Nothing of the section on screen.
        XCTAssertFalse(CatalogAuditGeometry.partIsShown(
            frame: CGRect(x: 0, y: -900, width: 402, height: 773), visible: visible, position: last))
    }
}
