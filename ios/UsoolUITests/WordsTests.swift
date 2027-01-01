import XCTest

/// G3-15: Words and the 99 Names (PRD 6.14, frames 09, 09b and 09c) for a returning user.
final class WordsTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        return app
    }

    @MainActor
    private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", name, "Tab, ")).firstMatch
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<60 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached")
    }

    /// The Words tab shows the three sets; the Names card opens the 99 Names, whose menu jumps to a Name, and
    /// "Back to Words" returns.
    @MainActor
    func testWordsAndTheNames() throws {
        let app = launch()
        let words = tab("Words", in: app)
        XCTAssertTrue(words.waitForExistence(timeout: 15), "The Words tab is there")
        words.tap()
        XCTAssertTrue(app.staticTexts["Belief"].waitForExistence(timeout: 5), "The first set")
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "words from the book, in three sets"))
                .firstMatch.exists, "The count line"
        )
        try app.auditJourney("Words")

        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "The 99 Names of God")).firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route.names"].waitForExistence(timeout: 5), "The Names open")
        XCTAssertTrue(app.staticTexts["Ar-Rahmaan"].exists || app.otherElements.matching(
            NSPredicate(format: "label CONTAINS %@", "Ar-Rahmaan")).firstMatch.exists, "The first Name")
        // A row the tab bar cuts in half reads as "Text clipped" with no element (H-53, Josh, 1 Jan 2027).
        try app.auditJourney("The 99 Names", approved: [.clippedWithNoElement])

        app.buttons["Go to a Name"].tap()
        // The menu is the system's: a swipe over it closes it, so the test picks a row it shows without scrolling.
        // Name 10 is far below the screen in the list.
        let row = app.buttons["10. Al-Mutakabbir"]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The menu lists the Names by number")
        row.tap()
        let target = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Al-Mutakabbir"))
            .firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 5) && target.isHittable, "The list jumped to Name 10")

        // The foot of the list: the header's back button is off screen there, so the one that can be tapped is the
        // button under the last Name.
        for _ in 0..<30 { app.scrollViews.firstMatch.swipeUp(velocity: .fast) }
        let backs = app.buttons.matching(NSPredicate(format: "label == %@", "Back to Words")).allElementsBoundByIndex
        let back = try XCTUnwrap(backs.first { $0.isHittable }, "\"Back to Words\" under the list can be reached")
        back.tap()
        XCTAssertTrue(app.staticTexts["Belief"].waitForExistence(timeout: 5), "Back on Words")
    }

    /// A word chip in a lesson opens Words on that word, tinted for a moment, and the lesson stays on the Path.
    @MainActor
    func testAWordLinkLandsOnItsWord() {
        let app = launch()
        let path = tab("Path", in: app)
        XCTAssertTrue(path.waitForExistence(timeout: 15), "The Path tab is there")
        path.tap()
        app.buttons["All lessons"].tap()
        let lesson = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "The 99 Names of God")).firstMatch
        XCTAssertTrue(lesson.waitForExistence(timeout: 5), "Lesson 2.4 is on the Path")
        lesson.tap()
        let chip = app.buttons["Dhikr, remembrance"]
        scroll(to: chip, in: app)
        chip.tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.words"].waitForExistence(timeout: 5), "Words opens")
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Dhikr"))
            .firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5), "The word is there")
        XCTAssertTrue(card.isHittable, "The list scrolled to the word")
        path.tap()
        XCTAssertTrue(
            app.buttons["Dhikr, remembrance"].waitForExistence(timeout: 5), "The lesson is still open on the Path"
        )
    }
}
