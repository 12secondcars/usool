import XCTest

/// An exact exception is seen only when its site produced the elementless finding, or a contrast finding on one of
/// the elements recorded for that site. Nothing else at the site counts, and nothing else on NameCard is approved.
final class CatalogAuditExactExceptionTests: XCTestCase {

    private let stageOneSite = AuditTarget(
        page: "StageAccordion", section: 1, part: 2, sections: 3, size: "accessibility5")

    private var stageOneException: ExactException {
        CatalogAuditApprovals.exactException(
            for: stageOneSite, message: CatalogAuditApprovals.elementlessContrastMessage)
    }

    private func nameCard(part: Int, size: String) -> AuditTarget {
        AuditTarget(page: "NameCard", section: 1, part: part, sections: 1, size: size)
    }

    func testTheElementlessFindingAtTheSiteCountsTheExceptionAsSeen() {
        let seen = CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .contrast, element: nil)
        XCTAssertEqual(seen, stageOneException)
    }

    func testASetAsideContrastFindingOnARecordedElementCountsTheExceptionAsSeen() {
        // XCUITest attributes the same finding to an element on some runs and to none on others.
        let recorded = CatalogAuditApprovals.exceptionElements[stageOneException] ?? []
        XCTAssertFalse(recorded.isEmpty, "the site has no recorded element")
        let seen = CatalogAuditApprovals.exceptionSeen(
            at: stageOneSite, auditType: .contrast, element: recorded.first)
        XCTAssertEqual(seen, stageOneException)
    }

    func testASetAsideContrastFindingOnAnUnrecordedElementAtTheSiteDoesNotCountAsSeen() {
        let other = RecordedElement(.staticText, label: "Some other text in the part")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .contrast, element: other))
        let wrongType = RecordedElement(.button, label: "4 of 4 done")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .contrast, element: wrongType))
    }

    func testARecordedElementOfAnotherSiteDoesNotCountHere() {
        let element = RecordedElement(.staticText, label: "Cell text")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .contrast, element: element))
    }

    func testASiteThatProducedNoContrastFindingLeavesItsExceptionStale() {
        let seen = CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .contrast, element: nil)
        let stale = CatalogAuditApprovals.staleExactExceptions(seen: Set([seen].compactMap { $0 }))
        XCTAssertFalse(stale.contains { $0.page == "StageAccordion" && $0.section == 1 })
        XCTAssertTrue(stale.contains { $0.page == "StageAccordion" && $0.section == 2 })
        XCTAssertEqual(CatalogAuditApprovals.staleExactExceptions(seen: []).count,
                       CatalogAuditApprovals.exactExceptions.count)
    }

    func testASetAsideFindingOfAnotherAuditTypeDoesNotCountAndNeitherDoesAnotherSite() {
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .dynamicType, element: nil))
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: stageOneSite, auditType: .textClipped, element: nil))
        let otherPart = AuditTarget(page: "StageAccordion", section: 1, part: 1, sections: 3, size: "accessibility5")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: otherPart, auditType: .contrast, element: nil))
    }

    private func stageSite(section: Int, part: Int) -> AuditTarget {
        AuditTarget(page: "StageAccordion", section: section, part: part, sections: 3, size: "accessibility5")
    }

    /// 30 Dec 2026: Josh measured then approved StageAccordion section 2 part 2, the elementless finding or the
    /// staticText '2 of 13 done', mirroring section 1 part 2.
    func testStageAccordionSectionTwoPartTwoIsApprovedWithItsRecordedElement() {
        let site = stageSite(section: 2, part: 2)
        let key = CatalogAuditApprovals.exactException(
            for: site, message: CatalogAuditApprovals.elementlessContrastMessage)
        XCTAssertNotNil(CatalogAuditApprovals.exactExceptions[key])
        XCTAssertEqual(
            CatalogAuditApprovals.exceptionElements[key], [RecordedElement(.staticText, label: "2 of 13 done")])
        XCTAssertEqual(CatalogAuditApprovals.exceptionSeen(at: site, auditType: .contrast, element: nil), key)
        XCTAssertEqual(
            CatalogAuditApprovals.exceptionSeen(
                at: site, auditType: .contrast, element: RecordedElement(.staticText, label: "2 of 13 done")), key)
        let other = RecordedElement(.staticText, label: "4 of 4 done")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: site, auditType: .contrast, element: other))
        // Neighbouring parts and sections stay unapproved.
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(
            at: stageSite(section: 2, part: 1), auditType: .contrast, element: nil))
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(
            at: stageSite(section: 3, part: 2), auditType: .contrast, element: nil))
        // Section 1 part 2 is still approved, with its own element.
        XCTAssertNotNil(CatalogAuditApprovals.exceptionSeen(
            at: stageSite(section: 1, part: 2), auditType: .contrast, element: nil))
    }

    /// 30 Dec 2026: the PrayerTimeCard exception no longer fires (0 of 5 runs), so Josh removed it.
    func testPrayerTimeCardSectionThreePartTwoIsNoLongerApproved() {
        let site = AuditTarget(page: "PrayerTimeCard", section: 3, part: 2, sections: 3, size: "accessibility5")
        XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: site, auditType: .contrast, element: nil))
        XCTAssertFalse(CatalogAuditApprovals.exactExceptions.keys.contains { $0.page == "PrayerTimeCard" })
        XCTAssertFalse(CatalogAuditApprovals.exceptionElements.keys.contains { $0.page == "PrayerTimeCard" })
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

    // MARK: Caps. An exact exception approves a site, not an unlimited number of findings at it.

    func testEveryExactExceptionHasACapOfAtLeastOneAndNothingElseHasOne() {
        let sites = Set(CatalogAuditApprovals.exactExceptions.keys)
        XCTAssertEqual(Set(CatalogAuditApprovals.maxFindings.keys), sites)
        for (site, cap) in CatalogAuditApprovals.maxFindings {
            XCTAssertGreaterThanOrEqual(cap, 1, "\(site) has a cap below one")
        }
    }

    /// 30 Dec 2026: with the audit page planning TourOverlay section 4 in the gaps (AuditPaintScan.sideMargin), no
    /// part cuts a card and the four H-42 (l) findings no longer appear, so Josh removed both exceptions.
    func testTourOverlaySectionFourIsNoLongerApproved() {
        for part in 1...5 {
            let site = AuditTarget(
                page: "TourOverlay", section: 4, part: part, sections: 4, size: "accessibility5")
            XCTAssertNil(CatalogAuditApprovals.exceptionSeen(at: site, auditType: .contrast, element: nil))
        }
        XCTAssertFalse(CatalogAuditApprovals.exactExceptions.keys.contains { $0.page == "TourOverlay" })
        XCTAssertFalse(CatalogAuditApprovals.exceptionElements.keys.contains { $0.page == "TourOverlay" })
        XCTAssertFalse(CatalogAuditApprovals.maxFindings.keys.contains { $0.page == "TourOverlay" })
    }

    func testARunAtOrUnderTheCapPassesAndOneOverItFailsNamingTheSite() {
        let key = stageOneException
        let cap = CatalogAuditApprovals.maxFindings[key] ?? 0
        XCTAssertNil(CatalogAuditApprovals.capExceededMessage(site: key, count: cap))
        let message = CatalogAuditApprovals.capExceededMessage(site: key, count: cap + 1)
        XCTAssertNotNil(message)
        XCTAssertTrue(message?.contains("StageAccordion") == true)
        XCTAssertTrue(message?.contains("section 1 part 2") == true)
        XCTAssertTrue(message?.contains("\(cap + 1)") == true)
        XCTAssertTrue(message?.contains("at most \(cap)") == true)
    }

    func testAnUnlistedSiteHasACapOfZero() {
        let key = CatalogAuditApprovals.exactException(
            for: nameCard(part: 2, size: "standard"), message: CatalogAuditApprovals.elementlessTextClippedMessage)
        XCTAssertNotNil(CatalogAuditApprovals.capExceededMessage(site: key, count: 1))
    }
}
