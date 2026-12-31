import XCTest

/// An exact exception is seen only when its site produced the elementless finding, or a contrast finding on one of
/// the elements recorded for that site. Nothing else at the site counts, and nothing else on NameCard is approved.
final class CatalogAuditExactExceptionTests: XCTestCase {

    private let tourSite = AuditTarget(
        page: "TourOverlay", section: 4, part: 3, sections: 4, size: "accessibility5")

    private var tourException: ExactException {
        CatalogAuditApprovals.exactException(
            for: tourSite, message: CatalogAuditApprovals.elementlessContrastMessage)
    }

    private func nameCard(part: Int, size: String) -> AuditTarget {
        AuditTarget(page: "NameCard", section: 1, part: part, sections: 1, size: size)
    }

    func testTheElementlessFindingAtTheSiteCountsTheExceptionAsSeen() {
        let seen = CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast, element: nil)
        XCTAssertEqual(seen, tourException)
    }

    func testASetAsideContrastFindingOnARecordedElementCountsTheExceptionAsSeen() {
        // XCUITest attributes the same finding to an element on some runs and to none on others.
        let recorded = CatalogAuditApprovals.exceptionElements[tourException] ?? []
        XCTAssertFalse(recorded.isEmpty, "the site has no recorded element")
        let seen = CatalogAuditApprovals.exceptionSeen(
            at: tourSite, auditType: .contrast, element: recorded.first)
        XCTAssertEqual(seen, tourException)
    }

    func testASetAsideContrastFindingOnAnUnrecordedElementAtTheSiteDoesNotCountAsSeen() {
        let other = RecordedElement(.staticText, label: "Some other text in the part")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast, element: other))
        let wrongType = RecordedElement(.button, label: "Short surahs for your prayer")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast, element: wrongType))
    }

    func testARecordedElementOfAnotherSiteDoesNotCountHere() {
        let element = RecordedElement(.staticText, label: "4 of 4 done")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast, element: element))
    }

    func testASiteThatProducedNoContrastFindingLeavesItsExceptionStale() {
        let seen = CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .contrast, element: nil)
        let stale = CatalogAuditApprovals.staleExactExceptions(seen: Set([seen].compactMap { $0 }))
        XCTAssertFalse(stale.contains { $0.page == "TourOverlay" && $0.part == 3 })
        XCTAssertTrue(stale.contains { $0.page == "TourOverlay" && $0.part == 2 })
        XCTAssertEqual(CatalogAuditApprovals.staleExactExceptions(seen: []).count,
                       CatalogAuditApprovals.exactExceptions.count)
    }

    func testASetAsideFindingOfAnotherAuditTypeDoesNotCountAndNeitherDoesAnotherSite() {
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .dynamicType, element: nil))
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: tourSite, auditType: .textClipped, element: nil))
        let otherPart = AuditTarget(page: "TourOverlay", section: 4, part: 1, sections: 4, size: "accessibility5")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: otherPart, auditType: .contrast, element: nil))
    }

    func testTheNameCardClipIsApprovedOnlyAtTheOneSizeAndPartTheRunReportsIt() {
        let message = CatalogAuditApprovals.elementlessTextClippedMessage
        let approved = CatalogAuditApprovals.approvedExactException(
            for: nameCard(part: 1, size: "standard"), message: message, hasElement: false)
        XCTAssertNotNil(approved)
        for (part, size) in [(2, "standard"), (1, "accessibility3"), (1, "accessibility5"), (2, "accessibility5")] {
            XCTAssertNil(
                CatalogAuditApprovals.approvedExactException(
                    for: nameCard(part: part, size: size), message: message, hasElement: false),
                "NameCard part \(part) at \(size) must not be approved")
        }
    }

    func testAnotherNameCardTextClippedMessageOrAnAttributedFindingIsNotApproved() {
        let site = nameCard(part: 1, size: "standard")
        XCTAssertNil(CatalogAuditApprovals.approvedExactException(
            for: site, message: "Text of this SwiftUI.AccessibilityNode may be clipped at larger Dynamic Type sizes.",
            hasElement: false))
        XCTAssertNil(CatalogAuditApprovals.approvedExactException(
            for: site, message: CatalogAuditApprovals.elementlessTextClippedMessage, hasElement: true))
    }

    func testNoBlanketNameCardApprovalRemains() {
        XCTAssertTrue(CatalogAuditApprovals.knownFalsePositives.keys.allSatisfy { $0.page != "NameCard" })
    }

    func testEveryRecordedElementBelongsToAnExactException() {
        for key in CatalogAuditApprovals.exceptionElements.keys {
            XCTAssertNotNil(CatalogAuditApprovals.exactExceptions[key], "\(key) has elements but no exception")
        }
    }
}
