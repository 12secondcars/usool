import XCTest

/// G3-05: Today for a returning user (seeded with the `new` starting point and no location), with a throwaway store.
final class TodayTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openToday() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        let greeting = app.staticTexts["Assalamu alaykum"]
        XCTAssertTrue(greeting.waitForExistence(timeout: 15), "A later launch lands on Today")
        return app
    }

    /// No location yet: the card asks for one. Continue is the first Essential lesson, wudu.
    @MainActor
    func testTheCardsForANewMuslimWithNoLocation() {
        let app = openToday()
        XCTAssertTrue(app.staticTexts["Add your location"].exists)
        XCTAssertTrue(app.buttons["Use my location"].exists)
        XCTAssertTrue(app.buttons["Choose a city"].exists)
        let wudu = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Wudu")).firstMatch
        XCTAssertTrue(wudu.exists, "Continue starts with wudu for a new Muslim")
        wudu.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route.lesson(id: \"3.3\")"].waitForExistence(timeout: 5))
    }

    /// Each tap on the counter adds one blessing, and the count is kept for the day.
    @MainActor
    func testTheCounterCountsAndKeepsTheDaysTotal() {
        let app = openToday()
        let counter = app.buttons["Count one blessing"]
        counter.firstMatch.swipeUp()
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        XCTAssertEqual(counter.value as? String, "0 of 10")
        counter.tap()
        counter.tap()
        XCTAssertEqual(counter.value as? String, "2 of 10")
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Today", "Tab, "))
            .firstMatch.tap()
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        XCTAssertEqual(counter.value as? String, "2 of 10")
    }

    /// "?" replays the tour from its first stop; Skip comes back to Today.
    @MainActor
    func testTheQuestionMarkReplaysTheTour() {
        let app = openToday()
        app.buttons["Replay the app tour"].tap()
        XCTAssertTrue(app.buttons["Start the tour"].waitForExistence(timeout: 5), "The tour starts at stop 1")
        app.buttons["Skip tour"].tap()
        XCTAssertTrue(app.staticTexts["Assalamu alaykum"].waitForExistence(timeout: 5))
    }
}
