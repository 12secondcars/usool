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

    func testTheVisibleAreaStartsUnderTheControlRow() throws {
        let area = try CatalogAuditRecorder.visibleArea(
            window: CGRect(x: 0, y: 0, width: 402, height: 874), controls: CGRect(x: 0, y: 0, width: 402, height: 122))
        XCTAssertEqual(area, CGRect(x: 0, y: 122, width: 402, height: 752))
    }

    func testAMissingControlRowFailsInsteadOfGivingTheWholeWindow() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        XCTAssertThrowsError(try CatalogAuditRecorder.visibleArea(window: window, controls: nil))
        XCTAssertThrowsError(try CatalogAuditRecorder.visibleArea(window: window, controls: .zero))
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

    // MARK: Off-screen findings and their coverage (H-42 e)

    private let section = CGRect(x: 0, y: 0, width: 402, height: 900)

    private func element(_ top: CGFloat, _ height: CGFloat, _ label: String = "Name", type: UInt = 48) -> AuditElement {
        AuditElement(frame: CGRect(x: 16, y: top, width: 300, height: height), in: section, type: type, label: label)
    }

    func testAnElementWhollyAboveTheAreaIsOffScreen() {
        // NextPrayerCard AX5 section 1 part 2: the Arabic prayer name at y 12 to 111, the area starting at 116.
        let frame = CGRect(x: 16, y: 12, width: 300, height: 99)
        XCTAssertEqual(CatalogAuditGeometry.placement(of: frame, in: visible), .whollyAbove)
    }

    func testAnElementWhollyBelowTheAreaIsOffScreen() {
        let frame = CGRect(x: 16, y: 880, width: 300, height: 60)
        XCTAssertEqual(CatalogAuditGeometry.placement(of: frame, in: visible), .whollyBelow)
    }

    func testAnElementTouchingTheEdgeIsStillOffScreen() {
        XCTAssertEqual(CatalogAuditGeometry.placement(of: CGRect(x: 0, y: 16, width: 50, height: 100), in: visible),
                       .whollyAbove)
        XCTAssertEqual(CatalogAuditGeometry.placement(of: CGRect(x: 0, y: 874, width: 50, height: 40), in: visible),
                       .whollyBelow)
    }

    func testAStraddlingElementIsSetAsideToo() {
        // Changed from "a straddling element is NOT set aside" by Josh's decision H-42 (h), 28 Dec 2026: the rule
        // of (e) also covers an element crossing an edge of the visible area, with the same coverage check.
        // ReportIssueSheet 'Lesson title' at y 78 to 129 against an area starting at 116.
        let top = CGRect(x: 0, y: 78, width: 300, height: 51)
        XCTAssertEqual(CatalogAuditGeometry.placement(of: top, in: visible), .straddling)
        XCTAssertTrue(Placement.straddling.isSetAside)
        // SettingsList 'Lock my notes with Face ID' at y 853 to 1012 against an area ending at 874.
        let bottom = CGRect(x: 0, y: 853, width: 300, height: 159)
        XCTAssertEqual(CatalogAuditGeometry.placement(of: bottom, in: visible), .straddling)
        XCTAssertTrue(Placement.whollyAbove.isSetAside)
        XCTAssertTrue(Placement.whollyBelow.isSetAside)
        XCTAssertFalse(Placement.whollyOnScreen.isSetAside)
    }

    func testAStraddlingElementCoveredWhollyOnScreenElsewhereIsIgnored() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.setAside(element(78, 51, "Lesson title"), part: 1, finding: "Contrast failed", placement: .straddling)
        coverage.recordWhollyOnScreen([element(78, 51, "Lesson title")], part: 2)
        XCTAssertEqual(coverage.setAsideCount, 1)
        XCTAssertEqual(coverage.failures(page: "ReportIssueSheet"), [])
    }

    func testAnUncoveredStraddlingElementFailsAndIsNamed() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.setAside(
            element(853, 159, "Lock my notes with Face ID"), part: 1, finding: "Text clipped", placement: .straddling)
        coverage.recordWhollyOnScreen([element(10, 40, "Other")], part: 1)
        let failures = coverage.failures(page: "SettingsList")
        XCTAssertEqual(failures.count, 1)
        XCTAssertTrue(failures[0].contains("SettingsList section 1"), failures[0])
        XCTAssertTrue(failures[0].contains("Lock my notes with Face ID"), failures[0])
        XCTAssertTrue(failures[0].contains("crosses an edge"), failures[0])
        XCTAssertTrue(failures[0].contains("part 1"), failures[0])
    }

    func testAStraddlingElementTallerThanTheAreaStillFailsAndIsReported() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.setAside(element(-20, 782, "Quran"), part: 1, finding: "Text clipped", placement: .straddling)
        coverage.recordWhollyOnScreen([element(-20, 782, "Quran")], part: 2)
        let failures = coverage.failures(page: "QuranBlock")
        XCTAssertEqual(failures.count, 1)
        XCTAssertTrue(failures[0].contains("taller than the visible area"), failures[0])
    }

    func testAnElementInsideTheAreaIsOnScreen() {
        XCTAssertEqual(CatalogAuditGeometry.placement(of: CGRect(x: 0, y: 300, width: 50, height: 100), in: visible),
                       .whollyOnScreen)
        // The area is judged with a point to spare, as the section check does.
        XCTAssertEqual(CatalogAuditGeometry.placement(of: CGRect(x: 0, y: 115.5, width: 50, height: 100), in: visible),
                       .whollyOnScreen)
    }

    func testASetAsideElementSeenWhollyOnScreenInAnotherPartPasses() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.setAside(element(12, 99), part: 2, finding: "Contrast failed")
        coverage.recordWhollyOnScreen([element(12, 99), element(200, 40, "Other")], part: 1)
        XCTAssertEqual(coverage.setAsideCount, 1)
        XCTAssertEqual(coverage.failures(page: "NextPrayerCard"), [])
    }

    func testCoverageDoesNotDependOnWhichPartCameFirst() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.recordWhollyOnScreen([element(12, 99)], part: 3)
        coverage.setAside(element(12, 99), part: 2, finding: "Contrast failed")
        XCTAssertEqual(coverage.failures(page: "NextPrayerCard"), [])
    }

    func testASetAsideElementNeverWhollyOnScreenFailsAndIsNamed() {
        var coverage = AuditCoverage(section: 2, visibleHeight: visible.height)
        coverage.setAside(element(12, 99, "from north, NE"), part: 2, finding: "Contrast failed")
        coverage.recordWhollyOnScreen([element(400, 40, "Other")], part: 1)
        let failures = coverage.failures(page: "QiblahMiniCard")
        XCTAssertEqual(failures.count, 1)
        XCTAssertTrue(failures[0].contains("QiblahMiniCard section 2"), failures[0])
        XCTAssertTrue(failures[0].contains("from north, NE"), failures[0])
        XCTAssertTrue(failures[0].contains("part 2"), failures[0])
        XCTAssertTrue(failures[0].contains("Contrast failed"), failures[0])
    }

    func testAnElementTallerThanTheAreaFailsAndIsReportedAsSuch() {
        // QuranBlock: 782 pt in a 758 pt area. It can never be wholly on screen, so it is never ignored.
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        let tall = element(-300, 782, "Quran")
        coverage.setAside(tall, part: 2, finding: "Text clipped")
        coverage.recordWhollyOnScreen([element(10, 40, "Other")], part: 1)
        let failures = coverage.failures(page: "QuranBlock")
        XCTAssertEqual(failures.count, 1)
        XCTAssertTrue(failures[0].contains("taller than the visible area"), failures[0])
        XCTAssertTrue(failures[0].contains("782"), failures[0])
        XCTAssertTrue(failures[0].contains("Quran"), failures[0])
    }

    func testIdentityIsTheFrameInTheSectionPlusTypeAndLabel() {
        let moved = AuditElement(
            frame: CGRect(x: 16, y: 512, width: 300, height: 99),
            in: CGRect(x: 0, y: 500, width: 402, height: 900), type: 48, label: "Name")
        // The same element in the section, whatever the scroll position of the part.
        XCTAssertEqual(moved, element(12, 99))
        XCTAssertNotEqual(element(12, 99), element(12, 99, "Other"))
        XCTAssertNotEqual(element(12, 99), element(12, 99, type: 49))
        XCTAssertNotEqual(element(12, 99), element(300, 99))
    }

    func testElementsWithAnEmptyLabelMatchByFrameAndType() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.setAside(element(12, 99, ""), part: 2, finding: "Text clipped")
        coverage.setAside(element(400, 99, ""), part: 2, finding: "Text clipped")
        coverage.recordWhollyOnScreen([element(12, 99, "")], part: 1)
        let failures = coverage.failures(page: "NameCard")
        XCTAssertEqual(failures.count, 1, "\(failures)")
        XCTAssertTrue(failures[0].contains("400"), failures[0])
    }

    func testTheSameElementSetAsideTwiceIsReportedOnce() {
        var coverage = AuditCoverage(section: 1, visibleHeight: visible.height)
        coverage.setAside(element(12, 99), part: 2, finding: "Contrast failed")
        coverage.setAside(element(12, 99), part: 3, finding: "Contrast failed")
        XCTAssertEqual(coverage.failures(page: "P").count, 1)
    }

    // MARK: The page must not move while the audit runs

    func testAPageThatStaysPutIsStill() {
        let frame = CGRect(x: 0, y: 141, width: 402, height: 300)
        XCTAssertNil(CatalogAuditGeometry.stillnessProblem(
            before: frame, now: frame.offsetBy(dx: 0, dy: 0.4), visible: visible, when: "during the audit"))
    }

    func testAPageThatMovedIsReported() {
        // QiblahMiniCard section 3 was read at y 141 and audited at y 994.
        let before = CGRect(x: 0, y: 141, width: 402, height: 300)
        let problem = CatalogAuditGeometry.stillnessProblem(
            before: before, now: before.offsetBy(dx: 0, dy: 853), visible: visible, when: "during the audit")
        XCTAssertNotNil(problem)
        XCTAssertTrue(problem?.contains("moved") ?? false, problem ?? "")
    }

    func testABlankScreenIsReportedEvenWhenTheFrameDidNotChange() {
        let frame = CGRect(x: 0, y: 994, width: 402, height: 300)
        let problem = CatalogAuditGeometry.stillnessProblem(
            before: frame, now: frame, visible: visible, when: "after the audit")
        XCTAssertTrue(problem?.contains("blank") ?? false, problem ?? "")
    }

    // MARK: A part's top edge must not cut an element (G2-78)

    func testAnElementEndingOnePointInsideTheAreaIsCutByTheTopEdge() {
        // StageAccordion section 1 part 2 at AX5: the stage header spans y -238.7 to 117.0, the area starts at 116.
        let header = CGRect(x: 20, y: -238.67, width: 362, height: 355.67)
        let text = CGRect(x: 36, y: 117, width: 330, height: 338)
        let cut = CatalogAuditGeometry.elementsCutByTopEdge([header, text], visible: visible)
        XCTAssertEqual(cut, [header])
    }

    func testElementsAboveAndBelowTheTopEdgeAreNotCut() {
        let above = CGRect(x: 20, y: -240, width: 362, height: 356)
        let below = CGRect(x: 36, y: 116, width: 330, height: 338)
        XCTAssertTrue(CatalogAuditGeometry.elementsCutByTopEdge([above, below], visible: visible).isEmpty)
    }

    func testAnElementTallerThanTheAreaIsNotReportedAsCut() {
        // It cannot start in a gap: the section itself, and a verse taller than the area.
        let tall = CGRect(x: 20, y: -238, width: 362, height: 1604)
        XCTAssertTrue(CatalogAuditGeometry.elementsCutByTopEdge([tall], visible: visible).isEmpty)
    }

    func testAnElementCutByTheBottomEdgeIsNotCutByTheTopEdge() {
        // The bottom edge is the coverage rule's business: the element is whole in the next part.
        let low = CGRect(x: 20, y: 700, width: 362, height: 300)
        XCTAssertTrue(CatalogAuditGeometry.elementsCutByTopEdge([low], visible: visible).isEmpty)
    }

    func testAHairlineDividerHalfAPointOverTheTopEdgeIsCut() {
        // DataTable section 1 part 2 at AX5: the plan began the part at 465.5, in the middle of the gap between two
        // rows, where a 1 pt divider is drawn. The page did not know the divider.
        let divider = CGRect(x: 36, y: 115.5, width: 330, height: 1)
        XCTAssertEqual(CatalogAuditGeometry.elementsCutByTopEdge([divider], visible: visible), [divider])
    }

    func testOnePixelOfAnElementAtTheTopEdgeIsPixelSnappingNotACut() {
        // StageAccordion section 2 part 2 at AX5: the stage header ends at 116.33, one pixel at 3x.
        let header = CGRect(x: 20, y: -239.33, width: 362, height: 355.67)
        XCTAssertTrue(CatalogAuditGeometry.elementsCutByTopEdge([header], visible: visible).isEmpty)
    }

    func testAnElementStartingAtTheEdgeToWithinFloatingPointNoiseIsNotCut() {
        // StageAccordion section 1 part 2 at AX3: y 115.99999999999989, the area starts at 116.
        let flush = CGRect(x: 28, y: 115.99999999999989, width: 346, height: 108.67)
        XCTAssertTrue(CatalogAuditGeometry.elementsCutByTopEdge([flush], visible: visible).isEmpty)
    }

    // MARK: The exact exceptions are found by the key a real finding builds

    func testTheKeyOfARealReportedFindingIsTheListedKey() {
        // The run reported DataTable at AX5, section 1 part 2: compactDescription "Contrast failed", no element,
        // detailedDescription "Contrast failed for SwiftUI.AccessibilityNode".
        let target = AuditTarget(page: "DataTable", section: 1, part: 2, sections: 3, size: "accessibility5")
        let key = CatalogAuditApprovals.exactException(
            for: target, message: "Contrast failed for SwiftUI.AccessibilityNode")
        XCTAssertNotNil(CatalogAuditApprovals.exactExceptions[key])
        // The short description is what failed to match before.
        let compact = CatalogAuditApprovals.exactException(for: target, message: "Contrast failed")
        XCTAssertNil(CatalogAuditApprovals.exactExceptions[compact])
    }

    func testEveryListedExceptionIsFoundByItsOwnTarget() {
        for listed in CatalogAuditApprovals.exactExceptions.keys {
            let target = AuditTarget(
                page: listed.page, section: listed.section, part: listed.part, sections: 9, size: listed.size)
            XCTAssertEqual(CatalogAuditApprovals.exactException(for: target, message: listed.message), listed)
        }
    }

    func testAnExceptionDoesNotMatchAnotherPartSectionOrSize() {
        let listed = CatalogAuditApprovals.exactExceptions.keys.first { $0.page == "DataTable" }!
        for (section, part, size) in [(listed.section + 1, listed.part, listed.size),
                                      (listed.section, listed.part + 1, listed.size),
                                      (listed.section, listed.part, "accessibility3"),
        ] {
            let target = AuditTarget(page: listed.page, section: section, part: part, sections: 9, size: size)
            XCTAssertNil(CatalogAuditApprovals.exactExceptions[
                CatalogAuditApprovals.exactException(for: target, message: listed.message)])
        }
    }

    func testTheTourOverlaySectionFourExceptionsAreListedForPartsTwoAndThreeOnly() {
        // H-42 (l): the run reports each part's finding twice; the key is the same, so two keys cover four reports.
        for part in [2, 3] {
            let target = AuditTarget(page: "TourOverlay", section: 4, part: part, sections: 4, size: "accessibility5")
            let key = CatalogAuditApprovals.exactException(
                for: target, message: "Contrast failed for SwiftUI.AccessibilityNode")
            XCTAssertNotNil(CatalogAuditApprovals.exactExceptions[key], "part \(part)")
        }
        for part in [1, 4, 5] {
            let target = AuditTarget(page: "TourOverlay", section: 4, part: part, sections: 4, size: "accessibility5")
            let key = CatalogAuditApprovals.exactException(
                for: target, message: "Contrast failed for SwiftUI.AccessibilityNode")
            XCTAssertNil(CatalogAuditApprovals.exactExceptions[key], "part \(part)")
        }
    }
}
