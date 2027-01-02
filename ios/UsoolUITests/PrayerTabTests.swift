import XCTest

/// G3-11: the Prayer tab (PRD 6.10, frame 07) for a returning user in Toronto at 3:10 PM on 29 Nov 2026, inside ʿAsr
/// with Maghrib next. A throwaway store never uses the network, so the times are the device's and the tab says so.
final class PrayerTabTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openPrayer(seed: String = "returning-toronto") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", seed, "-usool-now", "2026-11-29T15:10:00-05:00",
        ]
        app.launch()
        let tab = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Prayer", "Tab, "))
            .firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "The Prayer tab button")
        tab.tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.prayer"].waitForExistence(timeout: 5), "The Prayer tab")
        return app
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 where !element.isHittable {
            app.swipeUp()
        }
    }

    /// The place and date, the five prayers with Maghrib outlined as next, the device note, the qiblah and the fast,
    /// the times to avoid, the checklist and the method footnote.
    @MainActor
    func testTheTabShowsTheDayWithMaghribNext() throws {
        let app = openPrayer()
        XCTAssertTrue(app.staticTexts["Toronto · Sun 29 Nov 2026"].waitForExistence(timeout: 10), "Place and date")
        let next = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Next prayer: Maghrib, Sunset")).firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 10), "Maghrib is next at 3:10 PM")
        for prayer in ["Fajr, Dawn", "Zuhr, Midday", "ʿAsr, Afternoon", "ʿIshaʾ, Night"] {
            XCTAssertTrue(
                app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prayer))
                    .firstMatch.exists, prayer
            )
        }
        XCTAssertTrue(app.descendants(matching: .any)["prayerTab.deviceNote"].exists, "Offline: the phone's times")
        try app.auditJourney("prayer tab, top")
        // Toronto: 54.6° and 10,496 km (PRD 6.11, the frame's values).
        let compass = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Qiblah, 54.6 degrees"))
            .firstMatch
        scroll(to: compass, in: app)
        XCTAssertTrue(compass.exists, "The qiblah card")
        XCTAssertTrue(compass.label.contains("10,496"), compass.label)
        let suhur = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Suhur ends"))
        XCTAssertTrue(suhur.firstMatch.exists, "Suhur ends at Fajr")
        XCTAssertTrue(app.descendants(matching: .any)
            .matching(NSPredicate(format: "label ==[c] %@", "If fasting today")).firstMatch.exists, "The fasting card")
        let footnote = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Times: ISNA method."))
            .firstMatch
        scroll(to: footnote, in: app)
        XCTAssertTrue(app.descendants(matching: .any)["Times to avoid voluntary prayer"].exists, "The times to avoid")
        XCTAssertTrue(app.descendants(matching: .any)["Before every prayer"].exists, "The checklist")
        XCTAssertTrue(footnote.exists, "The footnote")
        let mark = app.buttons["Mark this lesson as learned"]
        scroll(to: mark, in: app)
        app.swipeUp()
        let bar = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Prayer", "Tab, "))
            .firstMatch
        XCTAssertLessThanOrEqual(mark.frame.maxY, bar.frame.minY, "At the end the lesson footer clears the tab bar")
        try app.auditJourney("prayer tab, bottom", approved: [.textWithNoElement])
    }

    /// "How to pray" opens the walkthrough; "Mark this lesson as learned" completes 3.7 and opens its check-in.
    @MainActor
    func testHowToPrayAndMarkingTheLessonLearned() {
        let app = openPrayer()
        let howToPray = app.buttons["How to pray"]
        XCTAssertTrue(howToPray.waitForExistence(timeout: 10), "How to pray")
        howToPray.tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.5"].waitForExistence(timeout: 5), "The walkthrough")
        app.buttons["Back to the path"].tap()
        let mark = app.buttons["Mark this lesson as learned"]
        XCTAssertTrue(app.descendants(matching: .any)["tab.prayer"].waitForExistence(timeout: 5), "Back on the tab")
        scroll(to: mark, in: app)
        mark.tap()
        XCTAssertTrue(app.descendants(matching: .any)["checkIn.3.7"].waitForExistence(timeout: 5), "The check-in")
    }

    /// With no place chosen the tab asks for one, and still teaches the lesson.
    @MainActor
    func testWithNoPlaceTheTabAsksForOne() throws {
        let app = openPrayer(seed: "returning")
        XCTAssertTrue(app.staticTexts["Add your location"].waitForExistence(timeout: 10), "The no-place state")
        XCTAssertTrue(app.buttons["Choose a city"].exists, "Choose a city")
        XCTAssertTrue(app.descendants(matching: .any)["Before every prayer"].exists)
        try app.auditJourney("prayer tab, no place")
    }
}
