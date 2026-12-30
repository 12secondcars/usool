import XCTest

/// The audit's text sizes, checked against the names they carry.
final class CatalogAuditTextSizeTests: XCTestCase {
    func testEachSizeLaunchesAtTheCategoryItIsNamedFor() {
        // Apple's names: AX1 is AccessibilityM, AX2 is AccessibilityL, AX3 is AccessibilityXL, AX4 is
        // AccessibilityXXL, AX5 is AccessibilityXXXL. The audit's "accessibility3" run once launched AX2.
        let ax3 = CatalogAuditTextSize.accessibility3
        let ax5 = CatalogAuditTextSize.accessibility5
        XCTAssertNil(CatalogAuditTextSize.standard.contentSizeCategory)
        XCTAssertEqual(ax3.contentSizeCategory, "UICTContentSizeCategoryAccessibilityXL")
        XCTAssertEqual(ax5.contentSizeCategory, "UICTContentSizeCategoryAccessibilityXXXL")
    }
}
