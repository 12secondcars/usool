import XCTest

/// G2-77. The system audit's Dynamic Type check changes the text size and changes it back. After that the amount
/// field of ZakatCalculator section 1 stayed taller than before (62 pt for 24 pt) and its card grew by 10 pt. This
/// runs that same check on the page and holds the field and the card to the heights they had before it.
final class ZakatCalculatorTextSizeTests: XCTestCase {
    private enum Start: String, CaseIterable {
        case standard = "UICTContentSizeCategoryL"
        case accessibility3 = "UICTContentSizeCategoryAccessibilityXL"
        case accessibility5 = "UICTContentSizeCategoryAccessibilityXXXL"
    }

    @MainActor
    private func openPage(_ start: Start) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += [
            "-componentCatalog", "-catalogAuditLayout", "-UIAccessibilityReduceMotionEnabled", "YES",
            "-UIPreferredContentSizeCategoryName", start.rawValue,
        ]
        app.launch()
        let row = app.buttons["catalog.ZakatCalculator"]
        var swipes = 0
        while !row.exists && swipes < 80 {
            app.swipeUp()
            swipes += 1
        }
        let opened = app.descendants(matching: .any)["catalogPage.ZakatCalculator"]
        for _ in 1...3 where !opened.exists {
            row.tap()
            _ = opened.waitForExistence(timeout: 5)
        }
        return app
    }

    @MainActor
    private func settle(_ app: XCUIApplication) {
        let section = app.descendants(matching: .any)["catalogSection.1"]
        var previous = section.frame
        for _ in 0..<40 {
            Thread.sleep(forTimeInterval: 0.25)
            let current = section.frame
            if current == previous, current != .zero { return }
            previous = current
        }
    }

    @MainActor
    private func check(_ start: Start) throws {
        let app = openPage(start)
        let section = app.descendants(matching: .any)["catalogSection.1"]
        XCTAssertTrue(section.waitForExistence(timeout: 20), "section 1 is on the page")
        settle(app)
        let field = section.textFields.firstMatch
        XCTAssertTrue(field.exists, "the amount field is in section 1")
        let (fieldBefore, cardBefore) = (field.frame.height, section.frame.height)
        try app.performAccessibilityAudit(for: .dynamicType) { _ in true }
        settle(app)
        XCTAssertEqual(field.frame.height, fieldBefore, accuracy: 0.5, "[\(start)] the field's height after the audit")
        XCTAssertEqual(section.frame.height, cardBefore, accuracy: 0.5, "[\(start)] the card's height after the audit")
    }

    @MainActor
    func testFieldAndCardKeepTheirHeightAfterTheDynamicTypeCheckAtStandard() throws {
        try check(.standard)
    }

    @MainActor
    func testFieldAndCardKeepTheirHeightAfterTheDynamicTypeCheckAtAX3() throws {
        try check(.accessibility3)
    }

    @MainActor
    func testFieldAndCardKeepTheirHeightAfterTheDynamicTypeCheckAtAX5() throws {
        try check(.accessibility5)
    }
}
