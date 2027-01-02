import XCTest

/// G3-18 and G3-19: Settings (PRD 6.17, no frame), opened from Today's gear. Every change applies at once; Location's
/// city search is fixed here with `-usool-places` (Ottawa and Oslo); Reset asks first, then starts Welcome again.
final class SettingsTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openSettings(seed: String, notifications: String = "allowed") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", seed, "-usool-places", "-usool-notifications", notifications,
            // The fixture's afternoon: from midnight to Fajr every tick is not started and reads "Fajr starts at…",
            // which the city test's "Fajr," query does not find.
            "-usool-now", "2026-11-29T15:10:00-05:00",
        ]
        app.launch()
        let gear = app.buttons["Settings"]
        XCTAssertTrue(gear.waitForExistence(timeout: 15), "Today's Settings gear")
        gear.tap()
        XCTAssertTrue(app.staticTexts["Settings"].waitForExistence(timeout: 5), "Settings' title")
        return app
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached")
    }

    /// The saved city and the defaults show in their rows; every section can be reached and passes the audit; About's
    /// pages open and come back.
    @MainActor
    func testTheGearOpensSettings() throws {
        let app = openSettings(seed: "returning-toronto")
        XCTAssertEqual(app.buttons["Location"].firstMatch.value as? String, "Toronto")
        XCTAssertEqual(app.buttons["Calculation method"].firstMatch.value as? String, "ISNA")
        XCTAssertEqual(app.buttons["ʿAsr time"].firstMatch.value as? String, "Follows your school")
        XCTAssertEqual(app.switches["Fajr"].value as? String, "0", "Reminders are off until turned on")
        try app.auditJourney("Settings")

        scroll(to: app.buttons["Currency"].firstMatch, in: app)
        try app.auditJourney("Settings, Learning and Zakah", approved: [.textWithNoElement])
        let why = app.buttons["Why Usool exists"].firstMatch
        scroll(to: why, in: app)
        try app.auditJourney("Settings, Privacy and About")

        why.tap()
        let dedication = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Rehman family")).firstMatch
        XCTAssertTrue(dedication.waitForExistence(timeout: 5), "The dedication")
        try app.auditJourney("Settings, Why Usool exists")
        app.buttons["Back"].tap()
        XCTAssertTrue(why.waitForExistence(timeout: 5), "Back on Settings")
    }

    /// No city yet: Location's search finds Ottawa, the row shows it, and Today then has prayer times.
    @MainActor
    func testChoosingACitySetsPrayerTimes() throws {
        let app = openSettings(seed: "returning")
        let location = app.buttons["Location"].firstMatch
        XCTAssertTrue(location.exists)
        location.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "The city search")
        field.tap()
        field.typeText("Ott")
        let ottawa = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Ottawa")).firstMatch
        XCTAssertTrue(ottawa.waitForExistence(timeout: 5), "Ottawa is offered")
        // Search closes the keyboard, so the audit reads the sheet and not the system keyboard's prediction bar
        // (its cells have no description even with autocorrection off; H-57 a).
        field.typeText("\n")
        XCTAssertTrue(ottawa.waitForExistence(timeout: 5), "The results stay after Search")
        try app.auditJourney("Settings, city search")
        ottawa.tap()
        XCTAssertTrue(location.waitForValue("Ottawa"), "Location shows the chosen city")

        app.buttons["Back"].firstMatch.tap()
        let fajr = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Fajr,")).firstMatch
        XCTAssertTrue(fajr.waitForExistence(timeout: 15), "Today has prayer times for Ottawa")
    }

    /// A choice of several opens the system's dialog, and the row shows the new choice at once.
    @MainActor
    func testAChoiceAppliesAtOnce() throws {
        let app = openSettings(seed: "returning-toronto")
        app.buttons["Calculation method"].firstMatch.tap()
        let mwl = app.buttons["Muslim World League"]
        XCTAssertTrue(mwl.waitForExistence(timeout: 5), "The methods")
        mwl.tap()
        XCTAssertTrue(app.buttons["Calculation method"].firstMatch.waitForValue("Muslim World League"))

        app.buttons["ʿAsr time"].firstMatch.tap()
        let hanafi = app.buttons["Hanafi"]
        XCTAssertTrue(hanafi.waitForExistence(timeout: 5), "The ʿAsr times")
        hanafi.tap()
        XCTAssertTrue(app.buttons["ʿAsr time"].firstMatch.waitForValue("Hanafi"))

        app.switches["Fajr"].tap()
        XCTAssertEqual(app.switches["Fajr"].value as? String, "1", "A reminder turns on")
    }

    /// G3-20: the first reminder turned on before the system has asked shows the reminders prompt; Turn on
    /// reminders (the system, scripted here, says yes) turns it on.
    @MainActor
    func testTheFirstReminderAsksFirst() throws {
        let app = openSettings(seed: "returning-toronto", notifications: "ask")
        app.switches["Maghrib"].tap()
        let allow = app.buttons["Turn on reminders"]
        XCTAssertTrue(allow.waitForExistence(timeout: 5), "The reminders prompt")
        XCTAssertTrue(app.staticTexts["A gentle reminder at each prayer?"].exists)
        try app.auditJourney("Settings, reminders prompt")
        allow.tap()
        XCTAssertTrue(app.switches["Maghrib"].waitForValue("1"), "Maghrib's reminder is on")
        XCTAssertEqual(app.switches["Fajr"].value as? String, "0", "Only the one turned on")
    }

    private static let resetMessage =
        "This clears your lessons, prayer log and notes on this phone. It can't be undone."

    /// Reset asks first (Cancel is the way out), then clears everything and Welcome starts again.
    @MainActor
    func testResetStartsWelcomeAgain() throws {
        let app = openSettings(seed: "returning-toronto")
        let reset = app.buttons["Reset progress"].firstMatch
        scroll(to: reset, in: app)
        reset.tap()
        let confirm = app.buttons["Reset everything"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "The confirm")
        XCTAssertTrue(app.staticTexts["Reset all progress?"].exists, "The confirm's title")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Settings, reset confirm"
        shot.lifetime = .keepAlways
        add(shot)
        // The system dialog's findings, approved by Josh on 1 Jan 2027: no-element text and the title (H-57 b), the
        // message (H-62).
        try app.auditJourney(
            "Settings, reset confirm",
            approved: [
                .textWithNoElement, .systemDialogText("Reset all progress?"), .systemDialogText(Self.resetMessage),
            ]
        )
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 10), "Welcome starts again")
    }
}

extension XCUIElement {
    /// Waits for the element's accessibility value to become `expected`.
    @MainActor
    func waitForValue(_ expected: String, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "value == %@", expected)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
