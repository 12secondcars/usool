import XCTest

/// G3-21 and E2E-8: `usool://lesson/3.3` opens the Wudu lesson on the Path, and `usool://words/islam/wudu` opens
/// Words on the word (PRD §4.2). A link that comes while the Opening shows waits for the tabs.
final class DeepLinkTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning"]
        app.launch()
        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label == %@", "Path")).firstMatch.waitForExistence(timeout: 15),
            "The tabs show"
        )
        return app
    }

    /// E2E-8: the lesson link opens lesson 3.3, then the word link opens Words on Wudu, on screen.
    @MainActor
    func testE2E8LinksOpenTheLessonAndTheWord() throws {
        let app = launch()
        app.open(try XCTUnwrap(URL(string: "usool://lesson/3.3")))
        XCTAssertTrue(
            app.staticTexts["Wudu: the ritual washing"].waitForExistence(timeout: 10), "Lesson 3.3 opens"
        )
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.3"].exists)
        try app.auditJourney("Deep link, lesson 3.3", lessonTitle: "Wudu: the ritual washing")
        app.open(try XCTUnwrap(URL(string: "usool://words/islam/wudu")))
        XCTAssertTrue(app.descendants(matching: .any)["tab.words"].waitForExistence(timeout: 10), "Words opens")
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Wudu,"))
            .firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5), "The word is there")
        XCTAssertTrue(card.isHittable, "The list scrolled to the word")
        // The landed list's audit is testAWordLinksLandingAudit.
    }

    /// Words scrolled to a word, audited on its own so E2E-8 runs to the end: when a row stops half under the status
    /// bar, the audit reports "Potentially inaccessible text" with no element. It depends on where the scroll stops,
    /// and a user's own scroll gives the same page; Josh approved that finding here on 1 Jan 2027 (H-60, with H-53).
    @MainActor
    func testAWordLinksLandingAudit() throws {
        let app = launch()
        app.open(try XCTUnwrap(URL(string: "usool://words/islam/wudu")))
        XCTAssertTrue(app.descendants(matching: .any)["tab.words"].waitForExistence(timeout: 10), "Words opens")
        try app.auditJourney("Deep link, word", approved: [.textWithNoElement])
    }

    /// A link to something the pack does not have leaves the app where it was.
    @MainActor
    func testAnUnknownLinkOpensNothing() throws {
        let app = launch()
        app.open(try XCTUnwrap(URL(string: "usool://lesson/9.9")))
        XCTAssertFalse(app.descendants(matching: .any)["lesson.9.9"].waitForExistence(timeout: 3), "No lesson opens")
        XCTAssertFalse(app.descendants(matching: .any)["lesson.3.3"].exists)
        XCTAssertTrue(app.buttons["Settings"].exists, "Still on Today, where the gear is")
    }
}
