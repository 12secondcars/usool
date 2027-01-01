import XCTest

/// G3-09: guide mode on the wudu lesson (PRD 6.7, "Step through it"): nine steps one per screen, Previous and Next,
/// Done on the last, and close back to the lesson. The screen staying awake is in the unit tests (`GuideModelTests`).
final class GuideModeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openWuduGuide(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"] + extra
        app.launch()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 15))
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Wudu: the ritual washing"))
            .firstMatch
        for _ in 0..<12 where !row.isHittable {
            app.swipeUp(velocity: .fast)
        }
        row.tap()
        let start = app.buttons["Step through it"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.descendants(matching: .any)["guideMode"].waitForExistence(timeout: 5))
        return app
    }

    /// docs/10 §2.2: finishing the Wudu guide, before any prayer is marked, offers reminders once the guide has
    /// closed; closing it part way does not.
    @MainActor
    func testFinishingTheGuideOffersReminders() {
        let app = openWuduGuide(["-usool-notifications", "ask"])
        app.buttons["Close step by step"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.3"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Turn on reminders"].waitForExistence(timeout: 2), "Closing is not finishing")
        app.buttons["Step through it"].tap()
        for number in 2...9 {
            app.buttons["Next step"].tap()
            XCTAssertTrue(app.staticTexts["Step \(number) of 9"].waitForExistence(timeout: 5))
        }
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Turn on reminders"].waitForExistence(timeout: 5), "The reminders prompt")
        XCTAssertTrue(app.staticTexts["A gentle reminder at each prayer?"].exists)
    }

    @MainActor
    func testNineStepsOneAtATimeThenDoneReturnsToTheLesson() {
        let app = openWuduGuide()
        XCTAssertTrue(app.staticTexts["Step 1 of 9"].exists)
        let first = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Step 1, Essential, Intention")).firstMatch
        XCTAssertTrue(first.exists, "step 1 reads its number, tag and title")
        XCTAssertFalse(app.buttons["Previous step"].isEnabled)
        for number in 2...9 {
            app.buttons["Next step"].tap()
            XCTAssertTrue(app.staticTexts["Step \(number) of 9"].waitForExistence(timeout: 5))
        }
        XCTAssertFalse(app.buttons["Next step"].exists)
        app.buttons["Previous step"].tap()
        XCTAssertTrue(app.staticTexts["Step 8 of 9"].waitForExistence(timeout: 5))
        app.buttons["Next step"].tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.3"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["guideMode"].exists)
    }

    @MainActor
    func testSwipingMovesBetweenStepsAndCloseReturnsToTheLesson() throws {
        let app = openWuduGuide()
        app.descendants(matching: .any)["guideMode"].swipeLeft()
        XCTAssertTrue(app.staticTexts["Step 2 of 9"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit { issue in
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail("guide mode: \(issue.compactDescription), \(element) | \(issue.detailedDescription)")
            return true
        }
        app.buttons["Close step by step"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.3"].waitForExistence(timeout: 5))
    }
}
