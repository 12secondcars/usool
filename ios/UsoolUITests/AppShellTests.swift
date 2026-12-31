import XCTest

/// G3-01 and G3-02: the Opening on launch, its routing, and the five tabs, with a throwaway store.
///
/// A launch under XCUITest returns once the app is idle, and the Opening's sliding bar keeps it busy, so the first
/// query often comes after the 2.0 s the Opening shows for. Tests that read the Opening hold it with
/// `-usool-opening-hold` and tap; `testTheOpeningMovesOnByItself` runs without the hold. The timing itself (2.0 s,
/// 3.0 s cap, 0.5 s before a tap) is tested in `OpeningModelTests`.
final class AppShellTests: XCTestCase {
    private static let tabs = ["Today", "Path", "Prayer", "Words", "Heart"]

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-usool-in-memory-store"] + arguments
        app.launch()
        return app
    }

    /// A tab of `UsoolTabBar`: the button that reads "Tab, n of 5" (its face is a second button with the same label,
    /// as in `CatalogInteractionTests`).
    @MainActor
    private func tab(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", title, "Tab, ")).firstMatch
    }

    /// PRD §6.0: a first launch shows the dedication and the Welcome link; begin goes to Welcome.
    @MainActor
    func testFirstLaunchShowsTheOpeningWithTheWelcomeLink() {
        let app = launch(["-usool-opening-hold"])
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10), "The Opening should show on a cold launch")
        XCTAssertTrue(app.buttons["First time here? Start with Welcome"].exists, "First launch shows the Welcome link")
        begin.tap()
        XCTAssertTrue(app.staticTexts["Step 1 of 3"].waitForExistence(timeout: 5), "A first launch goes to Welcome")
        XCTAssertFalse(begin.exists, "The Opening is gone")
    }

    /// A returning user never sees the Welcome link and lands on Today; every tab can be selected.
    @MainActor
    func testReturningLaunchGoesToTodayAndSwitchesAllFiveTabs() {
        let app = launch(["-usool-seed", "returning", "-usool-opening-hold"])
        let begin = app.buttons["Bismillah, let's begin"]
        XCTAssertTrue(begin.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["First time here? Start with Welcome"].exists)
        begin.tap()
        let today = tab("Today", in: app)
        XCTAssertTrue(today.waitForExistence(timeout: 5), "A later launch goes to the tabs")
        XCTAssertTrue(today.isSelected, "Today is the first tab")
        for name in Self.tabs.dropFirst() + ["Today"] {
            tab(name, in: app).tap()
            XCTAssertTrue(tab(name, in: app).isSelected, "\(name) should be selected after a tap")
            for other in Self.tabs where other != name {
                XCTAssertFalse(tab(other, in: app).isSelected, "\(other) should not be selected with \(name)")
            }
        }
    }

    /// PRD §6.0: with no tap the Opening moves on by itself (to Today for a returning user).
    @MainActor
    func testTheOpeningMovesOnByItself() {
        let app = launch(["-usool-seed", "returning"])
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: 15), "The Opening should move on without a tap")
        XCTAssertFalse(app.buttons["Bismillah, let's begin"].exists)
    }

    /// H-43 (a): when startup fails, the Opening stays and its button says Try again; pressing it runs startup
    /// again, and the app moves on as usual.
    @MainActor
    func testAFailedStartupOffersTryAgainWhichRecovers() {
        // No hold: a failed Opening never moves on, and after a good retry it moves on by itself.
        let app = launch(["-usool-seed", "returning", "-usool-fail-first-startup"])
        let tryAgain = app.buttons["Try again"]
        XCTAssertTrue(tryAgain.waitForExistence(timeout: 10), "A failed startup shows Try again")
        XCTAssertFalse(app.buttons["Bismillah, let's begin"].exists)
        tryAgain.tap()
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: 10), "A successful retry moves on to Today")
    }
}
