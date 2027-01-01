import XCTest

/// G3-22 to G3-25: the QA plan's end-to-end journeys (docs/13 §4.8) that no screen's own tests already walk: E2E-1
/// first run, E2E-5 offline, E2E-6 Settings and E2E-7 returning. E2E-2 is in LargeStepsTests, E2E-3 in
/// CheckinTests, E2E-4 in QiblahTests and E2E-8 in DeepLinkTests. Every store is a throwaway one, which never uses
/// the network.
final class JourneyTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", name, "Tab, ")).firstMatch
    }

    @MainActor
    private func tick(_ prayer: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(prayer),")).firstMatch
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp()
        }
    }

    /// E2E-1: a fresh install. The Opening moves on by itself to Welcome (its 2 to 3 s is timed in
    /// OpeningModelTests, since a launch under XCUITest returns only once the Opening's bar has stopped; see
    /// AppShellTests); the defaults (just took shahadah, not sure of a school) and Begin the path; the tour to its end;
    /// Today continues with wudu and, once location is allowed (scripted: downtown Toronto), shows the day's prayers;
    /// the Path opens on Essentials first.
    @MainActor
    func testE2E1FirstRun() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-location", "toronto", "-usool-notifications", "allowed",
            "-usool-now", "2026-11-29T15:10:00-05:00",
        ]
        app.launch()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 10), "The Opening moves on to Welcome")
        XCTAssertTrue(app.buttons["I just took my shahadah, Start with the essentials: wudu and prayer"].isSelected)
        app.buttons["Next"].tap()
        XCTAssertTrue(app.buttons["Not sure yet"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Not sure yet"].isSelected)
        app.buttons["Next"].tap()
        let begin = app.buttons["Begin the path"]
        XCTAssertTrue(begin.waitForExistence(timeout: 5))
        begin.tap()
        let start = app.buttons["Start the tour"]
        XCTAssertTrue(start.waitForExistence(timeout: 5), "The tour")
        start.tap()
        var stops = 0
        while app.buttons["Next"].exists, stops < 20 {
            app.buttons["Next"].tap()
            stops += 1
        }
        let finish = app.buttons["Go to Today"]
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        finish.tap()

        XCTAssertTrue(app.staticTexts["Assalamu alaykum"].waitForExistence(timeout: 5), "Today")
        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Wudu")).firstMatch.exists,
            "Continue is wudu"
        )
        app.buttons["Use my location"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Prayer times for where you are"].waitForExistence(timeout: 5), "Why first")
        // The prompt's own audit is testTodaysLocationPromptAudit, which fails until H-59 (e) is decided.
        let allow = app.buttons.matching(NSPredicate(format: "label == %@", "Use my location"))
            .allElementsBoundByIndex.last { $0.isHittable }
        try XCTUnwrap(allow, "The prompt's Use my location").tap()
        XCTAssertTrue(tick("Fajr", in: app).waitForExistence(timeout: 10), "Today shows the day's prayers")
        XCTAssertFalse(app.staticTexts["Add your location"].exists)
        try app.auditJourney("Today, first run with times")

        tab("Path", in: app).tap()
        XCTAssertTrue(app.buttons["Essentials first"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Essentials first"].isSelected, "The Path starts on Essentials first")
    }

    /// Today's location prompt, audited on its own so E2E-1 runs to the end: the audit reports "Choose a city
    /// instead" as clipped, the finding Josh approved on the PermissionPrompt catalog page (H-42 (d)). Whether that
    /// approval covers the prompt in a journey is his decision (H-59 (e)); until then this test fails.
    @MainActor
    func testTodaysLocationPromptAudit() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning", "-usool-location", "toronto"]
        app.launch()
        let use = app.buttons["Use my location"].firstMatch
        XCTAssertTrue(use.waitForExistence(timeout: 15), "Today's location card")
        use.tap()
        XCTAssertTrue(app.staticTexts["Prayer times for where you are"].waitForExistence(timeout: 5), "The prompt")
        try app.auditJourney("Today, location prompt")
    }

    /// E2E-7: a later launch shows the Opening (held here so it can be read), then Today, with no Welcome.
    @MainActor
    func testE2E7ReturningUser() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", "returning", "-usool-opening-hold"]
        app.launch()
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10), "The Opening shows first")
        begin.tap()
        XCTAssertTrue(app.staticTexts["Assalamu alaykum"].waitForExistence(timeout: 10), "Then Today")
        XCTAssertFalse(app.staticTexts["Step 1 of 3"].exists, "No Welcome")
        XCTAssertTrue(tab("Today", in: app).isSelected)
    }

    /// E2E-5: with no network at all, every screen still opens from the phone alone: Today's and the Prayer tab's
    /// times are worked out on the phone, and the Prayer tab says so.
    @MainActor
    func testE2E5OfflineEverythingRenders() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", "returning-toronto", "-usool-now", "2026-11-29T15:10:00-05:00",
            "-usool-notifications", "allowed",
        ]
        app.launch()
        XCTAssertTrue(tick("Fajr", in: app).waitForExistence(timeout: 15), "Today's prayers")

        tab("Path", in: app).tap()
        XCTAssertTrue(app.staticTexts["Your path"].waitForExistence(timeout: 5), "The Path")
        app.buttons["All lessons"].tap()
        let lesson = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Advice for the journey"))
            .firstMatch
        XCTAssertTrue(lesson.waitForExistence(timeout: 5))
        lesson.tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.1.1"].waitForExistence(timeout: 5), "A lesson")
        app.buttons["Back to the path"].firstMatch.tap()

        tab("Words", in: app).tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.words"].waitForExistence(timeout: 5), "Words")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "The 99 Names of God")).firstMatch.tap()
        XCTAssertTrue(
            app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Ar-Rahmaan"))
                .firstMatch.waitForExistence(timeout: 5),
            "The 99 Names"
        )

        tab("Prayer", in: app).tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.prayer"].waitForExistence(timeout: 5), "The Prayer tab")
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Calculated on your phone"))
            .firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10), "Times from the phone say so")
    }

    /// E2E-6: Hanafi as the school moves Today's ʿAsr later; a reminder turns on and off; Reset progress starts
    /// Welcome again. The notes lock needs Face ID, which the simulator has none of, so its row is not shown here
    /// (SettingsTests' unit tests cover it with a scripted authenticator). The reminders' recorded schedule is
    /// checked in PrayerRemindersTests.
    @MainActor
    func testE2E6SettingsApplyEverywhere() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", "returning-toronto", "-usool-now", "2026-11-29T15:10:00-05:00",
            "-usool-notifications", "allowed",
        ]
        app.launch()
        // At 3:10 PM both ʿAsr times have begun, so ʿAsr is a tick whose label carries its time.
        let asr = tick("ʿAsr", in: app)
        XCTAssertTrue(asr.waitForExistence(timeout: 15), "Today's ʿAsr")
        let before = asr.label

        app.buttons["Settings"].tap()
        let school = app.buttons["School of law"].firstMatch
        scroll(to: school, in: app)
        school.tap()
        let hanafi = app.buttons["Hanafi"]
        XCTAssertTrue(hanafi.waitForExistence(timeout: 5), "The schools")
        hanafi.tap()
        XCTAssertTrue(school.waitForValue("Hanafi"))

        let fajr = app.switches["Fajr"]
        scroll(to: fajr, in: app)
        fajr.tap()
        XCTAssertTrue(fajr.waitForValue("1"), "Fajr's reminder on")
        fajr.tap()
        XCTAssertTrue(fajr.waitForValue("0"), "and off again")

        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(asr.waitForExistence(timeout: 5), "Back on Today")
        XCTAssertNotEqual(asr.label, before, "Hanafi ʿAsr is later: \(before) → \(asr.label)")

        app.buttons["Settings"].tap()
        let reset = app.buttons["Reset progress"].firstMatch
        scroll(to: reset, in: app)
        reset.tap()
        let confirm = app.buttons["Reset everything"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "The confirm")
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 10), "Welcome starts again")
    }
}
