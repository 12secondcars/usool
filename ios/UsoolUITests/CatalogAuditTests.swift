import XCTest

/// Opens the debug component catalog (`-componentCatalog`) and runs the system accessibility audit on every
/// component page, at the top and again after scrolling, with zero issues allowed.
final class CatalogAuditTests: XCTestCase {
    private static let pages = [
        "UsoolText", "ArabicText", "UsoolButton", "IconButton", "Card", "Tag", "ProgressBar",
        "UsoolTabBar", "ScreenHeader", "LessonHeader",
        // Added in G1.
        "PhraseBlock", "QuranBlock", "QuoteBlock", "StepCard", "ChecklistCard", "Callout", "KeyPoints",
        "WordLinks", "NextLessonButton", "SectionHeading", "ReflectCard", "SchoolDiffCard", "SchoolFooter",
        "DataTable", "LessonTopBar", "UsoolDivider", "PrayerStep", "PrayerStructureTable", "ImamCard",
        "NisabCard", "ZakatCalculator", "RecipientGrid",
    ]

    /// The catalog list is longer than one screen, so a row below the fold is not in the accessibility tree
    /// until the list scrolls to it. Scrolls the list (never taps) until the row exists.
    @MainActor
    private func catalogRow(_ app: XCUIApplication, _ page: String) -> XCUIElement {
        let row = app.buttons["catalog.\(page)"]
        var swipes = 0
        while !row.exists && swipes < 8 {
            app.swipeUp()
            swipes += 1
        }
        if !row.exists {
            for _ in 0..<8 where !row.exists { app.swipeDown() }
        }
        return row
    }

    private func launchCatalog(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-componentCatalog"] + extraArguments
        app.launch()
        return app
    }

    /// Audit findings where the layout is correct and the audit's Dynamic Type heuristic disagrees. Approved by
    /// Josh on 2 Dec 2026 (docs/HUMAN-PENDING.md H-28). Each entry is exact (page, issue type, element label) and
    /// has its reason. Nothing else may be ignored, and an entry that stops occurring fails the test, so the
    /// list can only shrink.
    private struct KnownFalsePositive: Hashable {
        let page: String
        let type: XCUIAccessibilityAuditType.RawValue
        let label: String

        init(page: String, type: XCUIAccessibilityAuditType, label: String) {
            self.page = page
            self.type = type.rawValue
            self.label = label
        }
    }

    private static let tabLabelReason =
        "03 §8: tab labels cap at AX1 and show the Large Content Viewer on long press (Apple's tab bar guidance)"

    private static let knownFalsePositives: [KnownFalsePositive: String] = [
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Today"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Path"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Prayer"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Words"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Heart"): tabLabelReason,
        KnownFalsePositive(page: "ArabicText", type: .textClipped, label: "ٱللَّهُ أَكْبَرُ"):
            "Amiri shapes the takbir with the Allah ligature; it wraps without clipping at AX5 (ArabicTextTests)",
        KnownFalsePositive(page: "LessonHeader", type: .textClipped, label: "STAGE 3 · WORSHIP · LESSON 1 OF 9"):
            "tracked uppercase kicker; wraps without clipping at AX3 and AX5 (LessonHeaderTests)",
    ]

    private var seenFalsePositives: Set<KnownFalsePositive> = []

    /// Fails once per issue, naming the page and the element, so a failure says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication, page: String, scrolled: Bool) throws {
        try app.performAccessibilityAudit { issue in
            let key = KnownFalsePositive(page: page, type: issue.auditType, label: issue.element?.label ?? "")
            if Self.knownFalsePositives[key] != nil {
                self.seenFalsePositives.insert(key)
                return true
            }
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail("\(page)\(scrolled ? " (scrolled)" : ""): \(issue.compactDescription), \(element)")
            return true
        }
    }

    @MainActor
    func testCatalogListsEveryComponent() {
        let app = launchCatalog()
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        for page in Self.pages {
            XCTAssertTrue(catalogRow(app, page).exists, "\(page) is missing from the catalog")
        }
    }

    @MainActor
    func testEveryCatalogPagePassesTheAccessibilityAudit() throws {
        let app = launchCatalog()
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        for page in Self.pages {
            let row = catalogRow(app, page)
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(page) row")
            row.tap()
            XCTAssertTrue(app.descendants(matching: .any)["catalogPage.\(page)"].waitForExistence(timeout: 5), page)
            try audit(app, page: page, scrolled: false)
            app.swipeUp()
            try audit(app, page: page, scrolled: true)
            app.navigationBars.buttons.firstMatch.tap()
        }
        let stale = Set(Self.knownFalsePositives.keys).subtracting(seenFalsePositives)
        XCTAssertTrue(stale.isEmpty, "approved false positives no longer reported, remove them: \(stale)")
    }

    @MainActor
    func testDisabledButtonDoesNotFireAndEnabledDoes() {
        let app = launchCatalog()
        app.buttons["catalog.UsoolButton"].tap()
        let counter = app.staticTexts["buttonTapCount"]
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        XCTAssertEqual(counter.label, "Taps: 0")
        app.buttons["Count a tap"].tap()
        XCTAssertEqual(counter.label, "Taps: 1")
        let disabled = app.buttons["Blocked action"]
        XCTAssertTrue(disabled.exists)
        XCTAssertFalse(disabled.isEnabled)
        disabled.tap()
        XCTAssertEqual(counter.label, "Taps: 1")
    }

    @MainActor
    func testTabBarTabsAreSelectableAndReadNOfFive() {
        let app = launchCatalog()
        app.buttons["catalog.UsoolTabBar"].tap()
        let tabs = { (title: String) in
            app.buttons.matching(NSPredicate(format: "label == %@", title)).firstMatch
        }
        let path = tabs("Path")
        XCTAssertTrue(path.waitForExistence(timeout: 5))
        XCTAssertEqual(path.value as? String, "Tab, 2 of 5")
        XCTAssertFalse(path.isSelected)
        path.tap()
        XCTAssertTrue(tabs("Path").isSelected)
        XCTAssertFalse(tabs("Today").isSelected)
        XCTAssertEqual(tabs("Heart").value as? String, "Tab, 5 of 5")
    }
}
