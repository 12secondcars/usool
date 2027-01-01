import XCTest

/// G3-17: Circle (PRD 6.16, frame 11), opened from Today's "Your circle" button. Near you lists the partners the
/// directory gives within 50 km of the chosen city (fixed here with `-usool-directory`), or says why there are none.
final class CircleTests: XCTestCase {
    /// Circle's intro as the catalog has it (`circle.intro`), proven whole up to AX5 by CircleIntroWrapTests: Josh
    /// approved its "Text clipped" finding for the journeys on 1 Jan 2027 (H-55).
    private static let intro = "Books and apps inform you. Good friends carry you. Keep your old friends too: "
        + "Islam doesn't replace who you are, it brings out the best of you."

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openCircle(seed: String, directory: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store", "-usool-seed", seed, "-usool-directory", directory]
        app.launch()
        let button = app.buttons["Your circle"]
        XCTAssertTrue(button.waitForExistence(timeout: 15), "Today's Your circle button")
        button.tap()
        XCTAssertTrue(app.staticTexts["Your circle"].waitForExistence(timeout: 5), "Circle's title")
        return app
    }

    @MainActor
    private func element(containing text: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    private func scroll(to element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<10 where !(element.exists && element.isHittable) {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "\(element) can be reached")
    }

    /// Toronto with two partners nearby: the mentor card leads to Near you, which lists the Friday prayer and the
    /// circle; back returns to Today.
    @MainActor
    func testNearYouListsThePartners() throws {
        let app = openCircle(seed: "returning-toronto", directory: "near")
        XCTAssertTrue(app.staticTexts["Find a mentor"].exists, "The mentor card")
        try app.auditJourney("Circle", approved: [.wholeText(Self.intro)])

        app.buttons["See masjids near you"].tap()
        let masjid = element(containing: "TEST Masjid", in: app)
        XCTAssertTrue(masjid.waitForExistence(timeout: 5), "The Friday prayer row")
        scroll(to: masjid, in: app)
        XCTAssertTrue(element(containing: "TEST Circle", in: app).exists, "The circle row")
        XCTAssertTrue(masjid.label.contains("Friday prayer"), "The row says what it is: \(masjid.label)")
        try app.auditJourney("Circle, Near you", approved: [.wholeText(Self.intro)])

        app.buttons["Back to Today"].tap()
        XCTAssertFalse(app.staticTexts["Find a mentor"].waitForExistence(timeout: 2), "Back on Today")
    }

    /// No partners within 50 km: the empty state offers a Maps search for Friday prayer.
    @MainActor
    func testNoPartnersOffersFridayPrayer() throws {
        let app = openCircle(seed: "returning-toronto", directory: "none")
        let title = app.staticTexts["No partner masjids near you yet"]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "The no-partners state")
        scroll(to: app.buttons["Find Friday prayer near me"], in: app)
        try app.auditJourney(
            "Circle, no partners", approved: [.wholeText(Self.intro), .wholeText("Find Friday prayer near me")]
        )
    }

    /// No city chosen: Near you asks for one, and the button opens the prayer-times settings.
    @MainActor
    func testWithoutACityItAsksForOne() throws {
        let app = openCircle(seed: "returning", directory: "near")
        XCTAssertTrue(app.staticTexts["Find people near you"].waitForExistence(timeout: 5), "The no-location state")
        XCTAssertFalse(element(containing: "TEST Masjid", in: app).exists, "Nothing listed without a place")
        let choose = app.buttons["Choose a city"]
        scroll(to: choose, in: app)
        choose.tap()
        let settings = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "route.settings")).firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 5), "The prayer-times settings open")
    }
}
