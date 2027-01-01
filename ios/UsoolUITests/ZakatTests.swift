import XCTest

/// G3-13: the zakah lesson's live parts (PRD §6.12, prototype/Zakat.dc.html), with the nisab fixed at QA §4.3's
/// snapshot (gold 14,223.36 and silver 1,192.01 CAD) or with no nisab at all.
final class ZakatTests: XCTestCase {
    /// The lesson's title, whose "Text clipped" H-42 (b) approves.
    private static let title = "Purifying alms (zakah)"

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openTheZakahLesson(withNisab: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", "returning", "-AppleLocale", "en_CA", "-AppleLanguages", "(en)",
        ] + (withNisab ? ["-usool-nisab", "14223.36,1192.01"] : [])
        app.launch()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 15), "The Path tab is there")
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Purifying alms")).firstMatch
        // A full swipe can carry the row from under the tab bar to above the screen on the iPhone SE, so once it is
        // on screen it is nudged up with a short drag instead.
        for _ in 0..<12 where !(row.exists && row.isHittable) {
            if row.exists, row.frame.minY > 0, row.frame.minY < app.frame.maxY {
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -200)))
            } else {
                app.swipeUp()
            }
        }
        XCTAssertTrue(row.isHittable, "The zakah lesson is on the Path")
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.9"].waitForExistence(timeout: 5), "The lesson opens")
        return app
    }

    @MainActor
    private func element(beginningWith text: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<20 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached")
    }

    /// Frame `Zakat`'s compact bar (H-64 (d), Josh, 1 Jan 2027): back, the lesson's kicker and its title in one bar
    /// at the top, with no progress segments and no large header or "6 min read" under it.
    @MainActor
    func testTheLessonHasTheFramesCompactBar() {
        let app = openTheZakahLesson(withNisab: true)
        let title = app.staticTexts[Self.title]
        XCTAssertTrue(title.exists, "The title")
        XCTAssertLessThan(title.frame.maxY, 160, "The title is in the bar at the top: \(title.frame)")
        XCTAssertTrue(app.buttons["Back to the path"].exists, "The back button")
        XCTAssertTrue(element(beginningWith: "Stage 3 · Worship · Lesson 9", in: app).exists, "The kicker")
        XCTAssertFalse(element(beginningWith: "6 min read", in: app).exists, "No large header under the bar")
    }

    /// The nisab card shows today's values, and the calculator gives the three results the PRD names.
    @MainActor
    func testTheNisabAndTheThreeResults() throws {
        let app = openTheZakahLesson(withNisab: true)
        let card = element(beginningWith: "Nisab today · CAD", in: app)
        scroll(to: card, in: app)
        XCTAssertTrue(element(beginningWith: "Updated ", in: app).exists, "The card says when it was updated")
        XCTAssertTrue(element(beginningWith: "Gold", in: app).label.contains("$14,223"), "Gold's nisab is shown")
        let field = app.textViews["Try it with a number"].exists
            ? app.textViews["Try it with a number"] : app.textFields["Try it with a number"]
        scroll(to: field, in: app)
        let between = element(beginningWith: "Above silver, below gold", in: app)
        XCTAssertTrue(between.waitForExistence(timeout: 5), "8,000 is between the two nisab levels")
        XCTAssertTrue(between.label.contains("$200.00"), "8,000 owes $200.00: \(between.label)")
        // The QA figure's per-gram line, proven whole by NisabCardWrapTests (H-50, Josh, 1 Jan 2027).
        try app.auditJourney("the zakah lesson", lessonTitle: Self.title, approved: [.wholeText("$167.33 per gram")])

        // At the right edge, so the cursor lands after "8000" and the deletes clear it.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "20000")
        let above = element(beginningWith: "Above both nisab levels", in: app)
        XCTAssertTrue(above.waitForExistence(timeout: 5), "20,000 is above both")
        XCTAssertTrue(above.label.contains("$500.00"), "20,000 owes $500.00: \(above.label)")

        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "1000")
        let below = element(beginningWith: "Below the nisab", in: app)
        XCTAssertTrue(below.waitForExistence(timeout: 5), "1,000 is below the nisab")
        XCTAssertTrue(below.label.contains("$0.00"), "1,000 owes nothing: \(below.label)")
    }

    /// With no nisab and nothing cached, the card's place says so and there is no calculator to mislead.
    @MainActor
    func testWithNoNisabTheLessonSaysSo() throws {
        let app = openTheZakahLesson(withNisab: false)
        let line = app.descendants(matching: .any)["zakat.unavailable"]
        scroll(to: line, in: app)
        XCTAssertTrue(line.label.hasPrefix("Today's nisab needs the internet"), "The line says why: \(line.label)")
        XCTAssertFalse(app.textViews["Try it with a number"].exists, "No calculator without a nisab")
        XCTAssertFalse(app.textFields["Try it with a number"].exists, "No calculator without a nisab")
        try app.auditJourney("the zakah lesson with no nisab", lessonTitle: Self.title)
    }
}
