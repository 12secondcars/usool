import XCTest

/// G3-26: every screen PRD §4.2 maps to a prototype frame opens in the prototype's own state (Toronto, 29 Nov 2026,
/// after Zuhr, a returning user), and a screenshot of each is kept in the result bundle, named `fidelity.<Frame>`.
/// `ios/Scripts/fidelity-g3.sh` runs this class on the iPhone 17 and the iPhone SE at the default size and AX3 and
/// lays the screenshots beside the frames in `docs/fidelity/g3/`, for Josh's side-by-side approval.
/// The test fails when a screen does not open; the pictures are for review, not compared here.
final class FidelityCaptureTests: XCTestCase {
    /// The prototype's moment: Today's frame shows ʿAsr next at 2:24 PM on 29 Nov 2026 in Toronto.
    private static let now = "2026-11-29T13:30:00-05:00"

    override func setUp() {
        continueAfterFailure = false
    }

    /// The text size a run asks for (`FIDELITY_TEXT_SIZE=ax3` in the runner's environment), the default otherwise.
    private var textSize: [String] {
        ProcessInfo.processInfo.environment["FIDELITY_TEXT_SIZE"] == "ax3"
            ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"] : []
    }

    @MainActor
    private func launch(_ extra: [String] = ["-usool-seed", "returning-toronto"]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-now", Self.now] + extra + textSize
        app.launch()
        return app
    }

    @MainActor
    private func keep(_ frame: String, _ app: XCUIApplication) {
        Thread.sleep(forTimeInterval: 1)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "fidelity.\(frame)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", name, "Tab, ")).firstMatch
    }

    @MainActor
    private func open(_ link: String, in app: XCUIApplication, expecting identifier: String) throws {
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: 15), "Today is up")
        app.open(try XCTUnwrap(URL(string: link)))
        XCTAssertTrue(app.descendants(matching: .any)[identifier].waitForExistence(timeout: 10), "\(link) opened")
    }

    @MainActor
    private func lessonRow(_ title: String, in app: XCUIApplication) -> XCUIElement {
        let path = tab("Path", in: app)
        XCTAssertTrue(path.waitForExistence(timeout: 15))
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(title) is on the Path")
        return row
    }

    @MainActor
    private func reach(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<40 where !(element.exists && element.isHittable) {
            app.swipeUp()
        }
    }

    @MainActor
    func testOpeningAndWelcome() {
        let app = launch(["-usool-opening-hold"])
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10), "The Opening")
        keep("Splash", app)
        begin.tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 5), "Welcome")
        keep("Main", app)
        app.buttons["Next"].tap()
        XCTAssertTrue(app.staticTexts["Step 2 of 3"].waitForExistence(timeout: 5), "Welcome, step 2")
        app.buttons["Next"].tap()
        let start = app.buttons["Begin the path"]
        XCTAssertTrue(start.waitForExistence(timeout: 5), "Welcome, step 3")
        start.tap()
        let tour = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Quick tour")).firstMatch
        XCTAssertTrue(tour.waitForExistence(timeout: 5), "The tour")
        keep("Tour", app)
    }

    @MainActor
    func testTheTabs() {
        let app = launch()
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: 15))
        keep("Home", app)
        tab("Path", in: app).tap()
        XCTAssertTrue(app.buttons["All lessons"].waitForExistence(timeout: 5))
        keep("Path", app)
        tab("Prayer", in: app).tap()
        XCTAssertTrue(app.staticTexts["Prayer"].waitForExistence(timeout: 5))
        keep("Times", app)
        tab("Words", in: app).tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.words"].waitForExistence(timeout: 5))
        keep("Words", app)
        tab("Heart", in: app).tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.heart"].waitForExistence(timeout: 5))
        keep("Heart", app)
    }

    @MainActor
    func testTheLessonScreens() throws {
        // The nisab the frame shows (CAD 14,223 gold, 1,192 silver), as the Zakah journey gives it.
        let app = launch(["-usool-seed", "returning-toronto", "-usool-nisab", "14223.36,1192.01"])
        for (frame, id) in [
            ("Wudu", "3.3"), ("Prayer", "3.5"), ("PrayerMore", "3.6"), ("Zakat", "3.9"), ("Schools", "1.4"),
        ] {
            try open("usool://lesson/\(id)", in: app, expecting: "lesson.\(id)")
            keep(frame, app)
            app.terminate()
            app.launch()
        }
    }

    @MainActor
    func testTheLessonAndItsCheckIn() {
        let app = launch(["-usool-seed", "returning"])
        lessonRow("The three dimensions of Islam", in: app).tap()
        let check = app.buttons["Check your understanding"]
        XCTAssertTrue(check.waitForExistence(timeout: 5), "Lesson 1.3")
        keep("Lesson", app)
        reach(check, in: app)
        check.tap()
        XCTAssertTrue(app.descendants(matching: .any)["checkIn.1.3"].waitForExistence(timeout: 5), "The check-in")
        keep("Quiz", app)
    }

    @MainActor
    func testTheOtherScreens() {
        var app = launch()
        tab("Prayer", in: app).tap()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Qiblah, ")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "The qiblah card")
        reach(card, in: app)
        card.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route.qiblah"].waitForExistence(timeout: 5), "The compass")
        keep("Qibla", app)

        app.terminate()
        app = launch()
        tab("Words", in: app).tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "The 99 Names of God")).firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route.names"].waitForExistence(timeout: 5), "The Names")
        // One list of 99 (PRD §9 #7), so frame NamesMore has no screen of its own.
        keep("Names", app)

        app.terminate()
        app = launch(["-usool-seed", "returning", "-usool-directory", "near"])
        app.buttons["Your circle"].tap()
        XCTAssertTrue(app.staticTexts["Your circle"].waitForExistence(timeout: 5), "Circle")
        keep("Circle", app)

        app.terminate()
        app = launch(["-usool-seed", "returning"])
        lessonRow("How Islam is learned", in: app).tap()
        let link = app.buttons["Compare the four schools"]
        reach(link, in: app)
        link.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route.schoolsCompare.1"].waitForExistence(timeout: 5))
        keep("SchoolsCompare", app)
        let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Part 2:")).firstMatch
        reach(next, in: app)
        if next.exists {
            next.tap()
            XCTAssertTrue(app.descendants(matching: .any)["route.schoolsCompare.2"].waitForExistence(timeout: 5))
            keep("SchoolsCompare2", app)
        }
    }
}
