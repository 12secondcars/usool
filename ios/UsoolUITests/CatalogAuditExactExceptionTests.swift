import XCTest

/// An exact exception is seen when its site produced a contrast finding, with or without an element.
final class CatalogAuditExactExceptionTests: XCTestCase {

    private let tourSite = AuditTarget(
        page: "TourOverlay", section: 4, part: 2, sections: 4, size: "accessibility5")

    func testASetAsideContrastFindingAtTheSiteCountsTheExceptionAsSeen() {
        // XCUITest attributes the same finding to an element on some runs and to none on others.
        let seen = CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast)
        XCTAssertEqual(seen, CatalogAuditApprovals.exactException(
            for: tourSite, message: CatalogAuditApprovals.elementlessContrastMessage))
    }

    func testASiteThatProducedNoContrastFindingLeavesItsExceptionStale() {
        let seen = CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast)
        let stale = CatalogAuditApprovals.staleExactExceptions(seen: Set([seen].compactMap { $0 }))
        XCTAssertFalse(stale.contains { $0.page == "TourOverlay" && $0.part == 2 })
        XCTAssertTrue(stale.contains { $0.page == "TourOverlay" && $0.part == 3 })
        XCTAssertEqual(CatalogAuditApprovals.staleExactExceptions(seen: []).count,
                       CatalogAuditApprovals.exactExceptions.count)
    }

    func testASetAsideFindingOfAnotherAuditTypeDoesNotCountAndNeitherDoesAnotherSite() {
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .dynamicType))
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .textClipped))
        let otherPart = AuditTarget(page: "TourOverlay", section: 4, part: 1, sections: 4, size: "accessibility5")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: otherPart, auditType: .contrast))
    }
}
