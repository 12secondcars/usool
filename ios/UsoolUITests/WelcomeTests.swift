import XCTest

/// G3-03: Welcome, one step per screen (PRD §6.1), from a first launch with a throwaway store. The words are the
/// catalog's `welcome.*` values (docs/09 §7.2).
final class WelcomeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openWelcome() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-opening-hold"]
        app.launch()
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10))
        begin.tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 5), "Welcome opens on step 1")
        return app
    }

    /// The defaults count as answers, Back keeps them, and "Begin the path" opens the tour.
    @MainActor
    func testThreeStepsWithBackThenBeginThePathOpensTheTour() {
        let app = openWelcome()
        let refresh = app.buttons["I want to rebuild my basics, Work through every stage in order"]
        XCTAssertTrue(refresh.exists, "Step 1 lists the three starting points")
        XCTAssertTrue(app.buttons["I just took my shahadah, Start with the essentials: wudu and prayer"].isSelected)
        refresh.tap()
        XCTAssertTrue(refresh.isSelected)

        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Step 2 of 3"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Not sure yet"].isSelected, "Not sure yet is the default school")
        app.buttons["Hanafi"].tap()
        XCTAssertTrue(app.buttons["Hanafi"].isSelected)

        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 5))
        XCTAssertTrue(refresh.isSelected, "Back keeps the starting point")
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Hanafi"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Hanafi"].isSelected, "Back and Next keep the school")

        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Step 3 of 3"].waitForExistence(timeout: 5))
        let begin = app.buttons["Begin the path"]
        XCTAssertTrue(begin.exists, "The last step's button is Begin the path")
        begin.tap()
        let tour = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Quick tour")).firstMatch
        XCTAssertTrue(tour.waitForExistence(timeout: 5), "Welcome hands on to the tour")
    }

    /// "What's this?" opens the lesson on the schools of law in a sheet.
    @MainActor
    func testWhatsThisOpensTheSchoolsLesson() {
        let app = openWelcome()
        app.buttons["Next"].tap()
        let whatsThis = app.buttons["What's this?"]
        XCTAssertTrue(whatsThis.waitForExistence(timeout: 5))
        whatsThis.tap()
        let title = app.staticTexts["How Islam is learned"]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "The sheet shows the lesson")
    }
}
