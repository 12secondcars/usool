import XCTest

/// The audit's page list is static (`CatalogAuditShards`). This reads the catalog from the running app, which is the
/// truth, and fails when the list differs: a page added to or removed from the catalog without the list.
final class CatalogListTests: XCTestCase {
    @MainActor
    func testTheShardsListEveryPageOfTheLiveCatalogOnce() {
        let app = XCUIApplication()
        app.launchArguments += ["-componentCatalog"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        let pages = CatalogList.pagesFromTopToBottom(app)
        XCTAssertGreaterThanOrEqual(pages.count, 81, "the catalog list read short: \(pages)")
        XCTAssertEqual(Set(pages).count, pages.count, "a catalog row was read twice: \(pages)")
        XCTAssertEqual(CatalogAuditShards.problems(catalog: pages, shards: CatalogAuditShards.shards), [])
        XCTAssertEqual(CatalogAuditShards.allPages, pages, "the shards are in catalog order")
    }
}
