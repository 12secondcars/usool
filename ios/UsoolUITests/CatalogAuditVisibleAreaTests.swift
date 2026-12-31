import XCTest

/// Where the audit's visible area starts: under the page's control row, and nowhere if the row is missing.
final class CatalogAuditVisibleAreaTests: XCTestCase {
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
}
