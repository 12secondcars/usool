import XCTest

/// G3-05: Today's prayer times for a returning user who chose Toronto, at 3:10 PM on 29 Nov 2026 (after ʿAsr has
/// begun, before Maghrib). A throwaway store never uses the network, so the times are the device's own.
final class TodayPrayerTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openToday(notifications: String = "allowed") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", "returning-toronto", "-usool-now", "2026-11-29T15:10:00-05:00",
            "-usool-notifications", notifications,
        ]
        app.launch()
        XCTAssertTrue(tick("Fajr", in: app).waitForExistence(timeout: 15), "Today shows the day's ticks")
        return app
    }

    @MainActor
    private func tick(_ prayer: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(prayer),")).firstMatch
    }

    /// The next prayer is Maghrib; prayers that have begun can be ticked, and Undo takes a tick back.
    @MainActor
    func testATickShowsUndoWhichTakesItBack() {
        let app = openToday()
        XCTAssertTrue(app.staticTexts["Maghrib"].exists, "Maghrib is next at 3:10 PM")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Maghrib,")).firstMatch.exists)
        let zuhr = tick("Zuhr", in: app)
        XCTAssertTrue(zuhr.label.hasSuffix("not marked yet. Double-tap to mark as prayed."))
        zuhr.tap()
        XCTAssertTrue(app.staticTexts["Marked Zuhr as prayed."].waitForExistence(timeout: 5))
        XCTAssertTrue(tick("Zuhr", in: app).label.hasSuffix("prayed"))
        let undo = app.buttons["Undo"]
        let bar = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Today", "Tab, "))
            .firstMatch
        XCTAssertLessThanOrEqual(undo.frame.maxY, bar.frame.minY, "The toast sits above the tab bar")
        undo.tap()
        let unmarked = NSPredicate(format: "label ENDSWITH %@", "Double-tap to mark as prayed.")
        expectation(for: unmarked, evaluatedWith: tick("Zuhr", in: app))
        waitForExpectations(timeout: 5)
    }

    /// A prayer whose time has not begun is not marked; Today says when it starts.
    @MainActor
    func testAPrayerThatHasNotBegunSaysWhenItStarts() {
        let app = openToday()
        let isha = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "ʿIshaʾ starts at")).firstMatch
        XCTAssertTrue(isha.exists)
        isha.tap()
        let toast = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "ʿIshaʾ starts at")).firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 5))
    }

    /// The card's button opens the prayer walkthrough (lesson 3.5).
    @MainActor
    func testTheWalkthroughButtonOpensLessonThreePointFive() {
        let app = openToday()
        let walkthrough = app.buttons["Open the prayer walkthrough"]
        XCTAssertTrue(walkthrough.exists)
        walkthrough.tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.5"].waitForExistence(timeout: 5))
    }

    /// G3-20, docs/10 §2.2: once the first marked prayer's Undo has gone, Today offers reminders; a yes turns on all
    /// five (the system's answer is scripted).
    @MainActor
    func testAMarkedPrayerOffersReminders() throws {
        let app = openToday(notifications: "ask")
        tick("Zuhr", in: app).tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5), "Undo first, with nothing over it")
        let allow = app.buttons["Turn on reminders"]
        XCTAssertTrue(allow.waitForExistence(timeout: 15), "The reminders prompt after the toast")
        try app.auditJourney("Today, reminders prompt")
        allow.tap()
        XCTAssertFalse(allow.waitForExistence(timeout: 2), "The prompt closes")
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.switches["Fajr"].waitForExistence(timeout: 5))
        for prayer in ["Fajr", "Zuhr", "ʿAsr", "Maghrib", "ʿIshaʾ"] {
            XCTAssertEqual(app.switches[prayer].value as? String, "1", "\(prayer)'s reminder is on")
        }
    }
}
