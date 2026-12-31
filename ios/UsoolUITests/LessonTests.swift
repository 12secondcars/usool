import XCTest

/// G3-07: the lesson screen (PRD §6.5), opened from the Path for a returning user with a throwaway store.
final class LessonTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openFromPath(_ title: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 15))
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        return app
    }

    /// Scrolls the lesson until `element` can be tapped.
    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<40 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp(velocity: .fast)
        }
        XCTAssertTrue(element.isHittable, "\(element) is reachable at the end of the lesson")
    }

    /// The top bar shows the lesson's place in its stage, and back returns to the Path.
    @MainActor
    func testTheTopBarShowsThePlaceAndGoesBackToThePath() {
        let app = openFromPath("Advice for the journey")
        XCTAssertTrue(app.descendants(matching: .any)["lesson.1.1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Lesson 1 of 4"].exists || app.otherElements["Lesson 1 of 4"].exists)
        app.buttons["Back to the path"].tap()
        XCTAssertTrue(app.staticTexts["Your path"].waitForExistence(timeout: 5))
    }

    /// The final button completes the lesson and opens the next one in its place; back then returns to the Path,
    /// which counts the completed lesson.
    @MainActor
    func testTheFinalButtonOpensTheNextLessonAndThePathCountsIt() {
        let app = openFromPath("Advice for the journey")
        let next = app.buttons["Next: The human story"]
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        scroll(to: next, in: app)
        next.tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.1.2"].waitForExistence(timeout: 5))
        app.buttons["Back to the path"].tap()
        let progress = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "1 of ")).firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: 5), "The Path counts the completed lesson")
    }

    /// A lesson with a check-in ends with "Check your understanding", which opens it.
    @MainActor
    func testALessonWithACheckInOpensIt() {
        let app = openFromPath("The three dimensions of Islam")
        let check = app.buttons["Check your understanding"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        scroll(to: check, in: app)
        check.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["route.checkIn(lessonId: \"1.3\")"].waitForExistence(timeout: 5)
        )
    }

    /// "Report an issue" opens the sheet. UI tests never reach a server, so Send keeps the sheet and the text and
    /// says the report could not be sent; Cancel closes it.
    @MainActor
    func testAReportThatCannotBeSentKeepsTheSheetAndSaysSo() {
        let app = openFromPath("Advice for the journey")
        let report = app.buttons["Report an issue with this lesson"]
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        scroll(to: report, in: app)
        report.tap()
        let field = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let send = app.buttons["Send"]
        XCTAssertFalse(send.isEnabled, "Send waits for some text")
        field.tap()
        field.typeText("The second line is wrong.")
        send.tap()
        let failed = app.staticTexts["Couldn't send your report. Check your connection and try again."]
        XCTAssertTrue(failed.waitForExistence(timeout: 5))
        XCTAssertTrue(send.isEnabled, "Send is ready to try again")
        XCTAssertEqual(field.value as? String, "The second line is wrong.")
        app.buttons["Cancel"].tap()
        XCTAssertFalse(failed.waitForExistence(timeout: 2))
        XCTAssertTrue(report.exists, "Back on the lesson")
    }
}
