import XCTest

/// Opens the debug component catalog (`-componentCatalog`) and runs the system accessibility audit on every
/// component page, at the top and again after scrolling, with zero issues allowed.
final class CatalogAuditTests: XCTestCase {
    private static let pages = [
        "UsoolText", "ArabicText", "UsoolButton", "IconButton", "Card", "Tag", "ProgressBar",
        "UsoolTabBar", "ScreenHeader", "LessonHeader",
    ]

    private func launchCatalog(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-componentCatalog"] + extraArguments
        app.launch()
        return app
    }

    /// Fails once per issue, naming the page and the element, so a failure says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication, page: String, scrolled: Bool) throws {
        try app.performAccessibilityAudit { issue in
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail("\(page)\(scrolled ? " (scrolled)" : ""): \(issue.compactDescription), \(element)")
            return true
        }
    }

    @MainActor
    func testCatalogListsEveryComponent() {
        let app = launchCatalog()
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        for page in Self.pages {
            XCTAssertTrue(app.buttons["catalog.\(page)"].exists, "\(page) is missing from the catalog")
        }
    }

    @MainActor
    func testEveryCatalogPagePassesTheAccessibilityAudit() throws {
        let app = launchCatalog()
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        for page in Self.pages {
            let row = app.buttons["catalog.\(page)"]
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(page) row")
            row.tap()
            XCTAssertTrue(app.descendants(matching: .any)["catalogPage.\(page)"].waitForExistence(timeout: 5), page)
            try audit(app, page: page, scrolled: false)
            app.swipeUp()
            try audit(app, page: page, scrolled: true)
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    @MainActor
    func testDisabledButtonDoesNotFireAndEnabledDoes() {
        let app = launchCatalog()
        app.buttons["catalog.UsoolButton"].tap()
        let counter = app.staticTexts["buttonTapCount"]
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        XCTAssertEqual(counter.label, "Taps: 0")
        app.buttons["Count a tap"].tap()
        XCTAssertEqual(counter.label, "Taps: 1")
        let disabled = app.buttons["Blocked action"]
        XCTAssertTrue(disabled.exists)
        XCTAssertFalse(disabled.isEnabled)
        disabled.tap()
        XCTAssertEqual(counter.label, "Taps: 1")
    }

    @MainActor
    func testTabBarTabsAreSelectableAndReadNOfFive() {
        let app = launchCatalog()
        app.buttons["catalog.UsoolTabBar"].tap()
        let tabs = { (title: String) in
            app.buttons.matching(NSPredicate(format: "label == %@", title)).firstMatch
        }
        let path = tabs("Path")
        XCTAssertTrue(path.waitForExistence(timeout: 5))
        XCTAssertEqual(path.value as? String, "Tab, 2 of 5")
        XCTAssertFalse(path.isSelected)
        path.tap()
        XCTAssertTrue(tabs("Path").isSelected)
        XCTAssertFalse(tabs("Today").isSelected)
        XCTAssertEqual(tabs("Heart").value as? String, "Tab, 5 of 5")
    }
}
