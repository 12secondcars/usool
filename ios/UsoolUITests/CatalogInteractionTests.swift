import XCTest

/// Two journeys through the debug component catalog that are not audits: a disabled button does not fire, and the tab
/// bar's tabs are selectable and read "n of 5".
final class CatalogInteractionTests: XCTestCase {
    private func launchCatalog() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-componentCatalog", "-UIAccessibilityReduceMotionEnabled", "YES"]
        app.launch()
        return app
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
