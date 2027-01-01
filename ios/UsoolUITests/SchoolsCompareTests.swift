import XCTest

/// G3-14: Schools compared (PRD §6.13, frames 13 and 13b), opened from lesson 1.4's "Compare the four schools" for
/// a returning user whose school is not set, so the filter opens on all four.
final class SchoolsCompareTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openPartOne() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 15), "The Path tab is there")
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "How Islam is learned")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Lesson 1.4 is on the Path")
        row.tap()
        let link = app.buttons["Compare the four schools"]
        scroll(to: link, in: app)
        link.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["route.schoolsCompare.1"].waitForExistence(timeout: 5), "Part 1 opens"
        )
        return app
    }

    @MainActor
    /// Drags of a third of the screen, without momentum: a swipe on the iPhone SE moves more than a screen, so it
    /// can carry a button from below the view to above it between two looks.
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        let view = app.scrollViews.firstMatch
        for _ in 0..<60 where !(element.exists && element.isHittable) {
            let start = view.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            let end = view.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.37))
            // Holding at the end leaves the view where the finger stopped.
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached")
    }

    /// The filter opens on all four and narrows to one school; the summary line says which.
    @MainActor
    func testTheFilterNarrowsToOneSchool() throws {
        let app = openPartOne()
        XCTAssertTrue(app.staticTexts["Where the four schools differ"].exists, "The page's title")
        let summary = app.staticTexts["schools.summary"]
        XCTAssertTrue(summary.label.hasSuffix("differences on this page."), "All four: \(summary.label)")
        XCTAssertTrue(app.staticTexts["Touching someone of the opposite sex"].exists, "An issue from the pack")
        try app.auditJourney("Schools compared, all four")

        app.buttons["Maliki"].firstMatch.tap()
        XCTAssertTrue(
            summary.label.hasPrefix("Showing the Maliki ruling for each of the"), "One school: \(summary.label)"
        )
        XCTAssertTrue(
            app.staticTexts["Breaks it only when pleasure is intended or felt."].exists, "The Maliki ruling shows"
        )
        XCTAssertFalse(app.staticTexts["Never breaks wudu, with or without desire."].exists, "The Hanafi one does not")
        try app.auditJourney("Schools compared, Maliki")
    }

    /// Part 1 links on to part 2, part 2 ends with the way back to the Path, and back returns to the lesson.
    @MainActor
    func testThePartsLinkOnAndBackToThePath() {
        let app = openPartOne()
        let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Part 2:")).firstMatch
        scroll(to: next, in: app)
        next.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["route.schoolsCompare.2"].waitForExistence(timeout: 5), "Part 2 opens"
        )
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)["route.schoolsCompare.1"].waitForExistence(timeout: 5), "Back to part 1"
        )
        scroll(to: next, in: app)
        next.tap()
        let home = app.buttons["Back to the path"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 5), "Part 2 ends with the way back")
        scroll(to: home, in: app)
        home.tap()
        XCTAssertTrue(app.staticTexts["Your path"].waitForExistence(timeout: 5), "The Path, at its top")
    }
}
