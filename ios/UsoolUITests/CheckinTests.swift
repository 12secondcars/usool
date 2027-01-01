import XCTest

/// G3-08: the check-in (PRD §6.6, QA E2E-3 and CI-1 to CI-4), reached from lesson 1.3's final button for a returning
/// user with a throwaway store.
final class CheckinTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openCheckin() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 15))
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "The three dimensions of Islam"))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let check = app.buttons["Check your understanding"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        for _ in 0..<40 where !check.isHittable {
            app.scrollViews.firstMatch.swipeUp(velocity: .fast)
        }
        check.tap()
        XCTAssertTrue(app.descendants(matching: .any)["checkIn.1.3"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func option(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    /// CI-1 and CI-4: right, wrong, right scores 2 of 3; the last question's button is "See results". CI-3: Try
    /// again starts over. CI-2 lives in the unit tests: a revealed option cannot be tapped.
    @MainActor
    func testRightWrongRightScoresTwoOfThreeAndTryAgainStartsOver() {
        let app = openCheckin()
        let hint = app.staticTexts["Choose an answer. There's no penalty for getting it wrong."]
        XCTAssertTrue(hint.exists)
        option("Ihsan: refinement", in: app).tap()
        XCTAssertTrue(app.staticTexts["That’s right."].waitForExistence(timeout: 5))
        XCTAssertFalse(hint.exists)
        app.buttons["Next question"].tap()
        option("A Companion from Medina", in: app).tap()
        XCTAssertTrue(app.staticTexts["Not quite. Here’s why:"].waitForExistence(timeout: 5))
        app.buttons["Next question"].tap()
        option("Islam becomes a cultural habit", in: app).tap()
        let results = app.buttons["See results"]
        XCTAssertTrue(results.waitForExistence(timeout: 5))
        results.tap()
        XCTAssertTrue(app.staticTexts["2 of 3"].waitForExistence(timeout: 5))
        let pass = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Alhamdulillah.")).firstMatch
        XCTAssertTrue(pass.exists, "2 of 3 shows the lesson's pass message")
        app.buttons["Try again"].tap()
        XCTAssertTrue(hint.waitForExistence(timeout: 5))
        XCTAssertTrue(option("Ihsan: refinement", in: app).isEnabled)
    }

    /// The hint, and once answered the button, sit at the foot of the screen, as frame `Quiz` draws them
    /// (`margin-top: auto`; H-64 (c), Josh, 1 Jan 2027), not under the answers.
    @MainActor
    func testTheHintAndTheButtonSitAtTheFootOfTheScreen() {
        let app = openCheckin()
        let foot = app.windows.firstMatch.frame.maxY - 80
        let hint = app.staticTexts["Choose an answer. There's no penalty for getting it wrong."]
        XCTAssertTrue(hint.exists)
        XCTAssertGreaterThan(hint.frame.maxY, foot, "the hint ends at \(hint.frame.maxY), above the foot")
        option("Ihsan: refinement", in: app).tap()
        let next = app.buttons["Next question"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(next.frame.maxY, foot, "the button ends at \(next.frame.maxY), above the foot")
    }

    /// The close button returns to the lesson.
    @MainActor
    func testCloseReturnsToTheLesson() {
        let app = openCheckin()
        app.buttons["Close check-in"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.1.3"].waitForExistence(timeout: 5))
    }

    /// The results' button opens the reader's next lesson in place of 1.3, so back goes to the Path.
    @MainActor
    func testTheResultsOpenTheNextLessonAndBackGoesToThePath() {
        let app = openCheckin()
        for answer in ["Ihsan: refinement", "The angel Gabriel", "Islam becomes a cultural habit"] {
            option(answer, in: app).tap()
            let button = app.buttons.matching(NSPredicate(format: "label IN %@", ["Next question", "See results"]))
                .firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 5))
            button.tap()
        }
        let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Next: ")).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        let lesson = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "lesson.")).firstMatch
        XCTAssertTrue(lesson.waitForExistence(timeout: 5))
        XCTAssertNotEqual(lesson.identifier, "lesson.1.3")
        app.buttons["Back to the path"].tap()
        XCTAssertTrue(app.staticTexts["Your path"].waitForExistence(timeout: 5))
    }
}
