import XCTest

/// G3-06: the Path tab (PRD §6.4) for a returning user with a throwaway store.
final class PathTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openPath() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning", "-usool-opening-hold"]
        app.launch()
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10))
        begin.tap()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 5))
        path.tap()
        XCTAssertTrue(app.staticTexts["Your path"].waitForExistence(timeout: 5), "The Path tab shows its title")
        return app
    }

    /// The filter switches between Essentials first and All lessons; a non-essential lesson shows only under All.
    @MainActor
    func testTheFiltersSwitchWhatTheListShows() {
        let app = openPath()
        let all = app.buttons["All lessons"]
        XCTAssertTrue(all.exists)
        all.tap()
        XCTAssertTrue(all.isSelected)
        let firstLesson = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Advice for the journey"))
            .firstMatch
        XCTAssertTrue(firstLesson.waitForExistence(timeout: 5), "All lessons lists lesson 1.1")
        app.buttons["Essentials first"].tap()
        XCTAssertTrue(app.buttons["Essentials first"].isSelected)
        XCTAssertFalse(firstLesson.exists, "Essentials first hides a lesson that is not essential")
    }

    /// A row opens its lesson on the Path's own stack.
    @MainActor
    func testARowOpensItsLesson() {
        let app = openPath()
        app.buttons["All lessons"].tap()
        let firstLesson = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Advice for the journey"))
            .firstMatch
        XCTAssertTrue(firstLesson.waitForExistence(timeout: 5))
        firstLesson.tap()
        XCTAssertFalse(app.staticTexts["Your path"].waitForExistence(timeout: 2), "The lesson covers the Path")
    }
}
