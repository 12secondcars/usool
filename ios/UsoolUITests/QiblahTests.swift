import XCTest

/// G3-12 and E2E-4: the Qiblah compass (PRD 6.11, prototype/Qibla.dc.html) opened from the Prayer tab's qiblah card,
/// for a returning user in Toronto: 54.6 degrees NE, 10,496 km. The compass is scripted with `-usool-heading`.
final class QiblahTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openCompass(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", "returning-toronto", "-usool-now", "2026-11-29T15:10:00-05:00",
        ] + extra
        app.launch()
        let tab = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Prayer", "Tab, "))
            .firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "The Prayer tab button")
        tab.tap()
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Qiblah, 54.6 degrees")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "The qiblah card")
        for _ in 0..<8 where !card.isHittable {
            app.swipeUp()
        }
        card.tap()
        XCTAssertTrue(app.descendants(matching: .any)["route.qiblah"].waitForExistence(timeout: 5), "The compass")
        return app
    }

    @MainActor
    private func text(beginningWith prefix: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    @MainActor
    private func text(containing part: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    /// Off: the bearing, the distance and the city, "Turn on compass"; on, a heading of 30 says turn right 25 and
    /// hides the start button and the manual dial; the back button returns to the Prayer tab.
    @MainActor
    func testTheCompassSaysWhichWayToTurn() throws {
        let app = openCompass(["-usool-heading", "30"])
        XCTAssertTrue(app.staticTexts["Find the qiblah"].exists, "The heading")
        XCTAssertTrue(text(containing: "Compass is off.", in: app).exists, "The dial while off")
        XCTAssertTrue(text(beginningWith: "Qiblah, 54.6", in: app).exists, "The bearing")
        XCTAssertTrue(text(containing: "10,496", in: app).exists, "The distance")
        XCTAssertTrue(text(containing: "Toronto", in: app).exists, "The city")
        try app.auditJourney("qiblah, off")

        app.buttons["Turn on compass"].tap()
        XCTAssertTrue(text(containing: "Turn right 25°", in: app).waitForExistence(timeout: 5), "Turn right 25°")
        XCTAssertFalse(app.buttons["Turn on compass"].exists, "The start button goes once the compass reads")
        XCTAssertFalse(app.sliders.firstMatch.exists, "The manual dial goes once the compass reads")
        try app.auditJourney("qiblah, turning")

        app.buttons["Back to prayer times"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["tab.prayer"].waitForExistence(timeout: 5), "Back on the tab")
    }

    /// E2E-4: facing 54 degrees is within 5 of the qiblah: "You're facing the qiblah".
    @MainActor
    func testFacingTheQiblahSaysSo() throws {
        let app = openCompass(["-usool-heading", "54"])
        app.buttons["Turn on compass"].tap()
        XCTAssertTrue(
            text(containing: "You’re facing the qiblah", in: app).waitForExistence(timeout: 5), "Facing the qiblah"
        )
        try app.auditJourney("qiblah, aligned")
    }

    /// No compass: the line says so, and the manual dial turns the rose instead.
    @MainActor
    func testWithNoCompassTheDialStandsIn() throws {
        let app = openCompass(["-usool-no-compass"])
        app.buttons["Turn on compass"].tap()
        XCTAssertTrue(
            text(beginningWith: "This iPhone can't read a compass heading", in: app).waitForExistence(timeout: 5),
            "The no-compass line"
        )
        let dial = app.sliders.firstMatch
        for _ in 0..<12 where !dial.isHittable {
            app.swipeUp()
        }
        dial.adjust(toNormalizedSliderPosition: 0.05)
        XCTAssertTrue(text(containing: "Turn right", in: app).waitForExistence(timeout: 5), "The dial turns the rose")
        XCTAssertTrue(app.staticTexts["Getting an accurate reading"].exists, "The tips")
        try app.auditJourney("qiblah, no compass", approved: [.textWithNoElement])
    }
}
