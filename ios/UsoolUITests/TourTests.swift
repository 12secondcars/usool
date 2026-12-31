import XCTest

/// G3-04: the quick tour (PRD §6.2) after Welcome on a first launch, with a throwaway store. The stops' text is the
/// pack's; the controls are the catalog's `tour.*` words (docs/09 §7.12).
final class TourTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openTour() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-opening-hold"]
        app.launch()
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10))
        begin.tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 5))
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Step 2 of 3"].waitForExistence(timeout: 5))
        app.buttons["Next"].tap()
        let beginThePath = app.buttons["Begin the path"]
        XCTAssertTrue(beginThePath.waitForExistence(timeout: 5))
        beginThePath.tap()
        XCTAssertTrue(header(app).waitForExistence(timeout: 5), "Welcome hands on to the tour")
        return app
    }

    @MainActor
    private func header(_ app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Quick tour")).firstMatch
    }

    @MainActor
    private func today(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Today", "Tab, ")).firstMatch
    }

    /// Skip ends the tour on Today, and the tour is not shown again on this run.
    @MainActor
    func testSkipGoesToToday() {
        let app = openTour()
        XCTAssertTrue(app.buttons["Start the tour"].exists, "The first stop's button is Start the tour")
        app.buttons["Skip tour"].tap()
        XCTAssertTrue(today(app).waitForExistence(timeout: 5), "Skip goes to Today")
        XCTAssertTrue(today(app).isSelected)
        XCTAssertFalse(header(app).exists)
    }

    /// Next walks every stop; the last one has no Skip and its button is Go to Today.
    @MainActor
    func testNextWalksEveryStopToGoToToday() {
        let app = openTour()
        app.buttons["Start the tour"].tap()
        var steps = 0
        while app.buttons["Next"].exists, steps < 20 {
            app.buttons["Next"].tap()
            steps += 1
        }
        let finish = app.buttons["Go to Today"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5), "The last stop's button is Go to Today")
        XCTAssertFalse(app.buttons["Skip tour"].exists, "There is no Skip on the last stop")
        finish.tap()
        XCTAssertTrue(today(app).waitForExistence(timeout: 5))
    }
}
