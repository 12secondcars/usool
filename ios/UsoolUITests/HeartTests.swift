import XCTest

/// G3-16: the Heart tab (PRD 6.15, frame 10) for a returning user: the four states are a check-in that opens the one
/// chosen, and the page ends with the way into stage 4's lessons.
final class HeartTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openHeart() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        let heart = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Heart", "Tab, "))
            .firstMatch
        XCTAssertTrue(heart.waitForExistence(timeout: 15), "The Heart tab is there")
        heart.tap()
        XCTAssertTrue(app.staticTexts["Refining the heart"].waitForExistence(timeout: 5), "The Heart's title")
        return app
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<40 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached")
    }

    /// No state is open at first; choosing one opens it with its phrase, choosing it again closes it.
    @MainActor
    func testTheFourStatesAreACheckIn() throws {
        let app = openHeart()
        XCTAssertFalse(app.staticTexts["Astaghfirullah"].exists, "No state is open at first")
        try app.auditJourney("Heart")

        let slip = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "When you slip")).firstMatch
        scroll(to: slip, in: app)
        slip.tap()
        XCTAssertTrue(app.staticTexts["Astaghfirullah"].waitForExistence(timeout: 5), "The chosen state opens")
        XCTAssertTrue(slip.isSelected, "The chosen state says so")
        try app.auditJourney("Heart, a state chosen")

        slip.tap()
        XCTAssertFalse(app.staticTexts["Astaghfirullah"].waitForExistence(timeout: 2), "Choosing it again closes it")
    }

    /// The page ends with the vices, the virtues and noble character, then the first lesson of stage 4.
    @MainActor
    func testThePageLeadsIntoStageFour() {
        let app = openHeart()
        let link = app.buttons["Study the heart, lesson by lesson"]
        scroll(to: link, in: app)
        XCTAssertTrue(app.staticTexts["Noble character"].exists, "The last section is there")
        link.tap()
        XCTAssertTrue(app.staticTexts["Human consciousness"].waitForExistence(timeout: 5), "Lesson 4.1 opens")
    }
}
