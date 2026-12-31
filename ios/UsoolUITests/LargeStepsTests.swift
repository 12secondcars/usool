import XCTest

/// G3-10: the prayer walkthrough's Large steps and the "pray now" bridge (PRD 6.8, 10 Onboarding §3.1, QA E2E-2), for
/// a returning user in Toronto at 3:10 PM on 29 Nov 2026, inside ʿAsr. The screen staying awake is in the unit tests.
final class LargeStepsTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openWalkthrough() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-usool-in-memory-store", "-usool-seed", "returning-toronto", "-usool-now", "2026-11-29T15:10:00-05:00",
        ]
        app.launch()
        let path = app.buttons.matching(NSPredicate(format: "label == %@ AND value BEGINSWITH %@", "Path", "Tab, "))
            .firstMatch
        XCTAssertTrue(path.waitForExistence(timeout: 15))
        path.tap()
        app.buttons["All lessons"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "How to pray")).firstMatch
        for _ in 0..<12 where !row.isHittable {
            app.swipeUp(velocity: .fast)
        }
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.5"].waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func label(_ prefix: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// E2E-2: the bridge names ʿAsr; Pray with the guide opens Large steps; Done on step 12 lands on Today, which
    /// offers to mark ʿAsr; marking it says "May God accept it from you."
    @MainActor
    func testTheBridgeLeadsThroughLargeStepsToMarkingAsr() {
        let app = openWalkthrough()
        let bridge = app.descendants(matching: .any)["prayNow"]
        for _ in 0..<60 where !app.buttons["Pray with the guide"].isHittable {
            app.swipeUp(velocity: .fast)
        }
        XCTAssertTrue(bridge.exists)
        XCTAssertTrue(label("It's ʿAsr time now. Ready to pray it?", in: app).exists)
        app.buttons["Pray with the guide"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["largeSteps"].waitForExistence(timeout: 5))
        XCTAssertTrue(label("Step 1 of 12", in: app).exists)
        for number in 2...12 {
            app.buttons["Next step"].tap()
            XCTAssertTrue(label("Step \(number) of 12", in: app).waitForExistence(timeout: 5))
        }
        app.buttons["Done"].tap()
        let mark = app.buttons["Mark ʿAsr as prayed"]
        XCTAssertTrue(mark.waitForExistence(timeout: 10), "Today offers to mark ʿAsr")
        mark.tap()
        XCTAssertTrue(app.staticTexts["May God accept it from you."].waitForExistence(timeout: 5))
        let asr = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "ʿAsr,")).firstMatch
        XCTAssertTrue(asr.label.hasSuffix("prayed"))
        XCTAssertFalse(mark.exists)
    }

    /// "Large steps" above the steps; a tap anywhere moves on; close returns to the walkthrough.
    @MainActor
    func testTapAnywhereAdvancesAndCloseReturnsToTheWalkthrough() throws {
        let app = openWalkthrough()
        app.buttons["Large steps"].tap()
        let cover = app.descendants(matching: .any)["largeSteps"]
        XCTAssertTrue(cover.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Previous step"].isEnabled)
        label("Step 1 of 12", in: app).tap()
        XCTAssertTrue(label("Step 2 of 12", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Tap anywhere for the next step"].exists)
        try app.performAccessibilityAudit { issue in
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail("large steps: \(issue.compactDescription), \(element) | \(issue.detailedDescription)")
            return true
        }
        app.buttons["Close large steps"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["lesson.3.5"].waitForExistence(timeout: 5))
    }
}
