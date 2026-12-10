import XCTest

/// Opens the debug component catalog (`-componentCatalog`) and runs the system accessibility audit on every
/// component page at the top and again at every section, with zero issues allowed.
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
    /// Josh: seven on 2 Dec 2026 (docs/HUMAN-PENDING.md H-28) and the takbir on the PhraseBlock and PrayerStep
    /// pages on 10 Dec 2026 (H-34). Each entry is exact (page, issue type, element label) and has its reason.
    /// Nothing else may be ignored, and an entry that stops occurring fails the test, so the list only grows
    /// when Josh approves an entry.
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

    /// The takbir as the audit reports it: the label of `PreviewSamples.takbir` in UsoolUI.
    private static let takbir = "ٱللَّهُ أَكْبَرُ"

    private static let knownFalsePositives: [KnownFalsePositive: String] = [
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Today"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Path"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Prayer"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Words"): tabLabelReason,
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Heart"): tabLabelReason,
        KnownFalsePositive(page: "ArabicText", type: .textClipped, label: takbir):
            "Amiri shapes the takbir with the Allah ligature; it wraps without clipping at AX5 (ArabicTextTests)",
        KnownFalsePositive(page: "PhraseBlock", type: .textClipped, label: takbir):
            "H-34: the ArabicText takbir in Amiri; drawn in full in phraseblock_short_default (PhraseBlockTests)",
        KnownFalsePositive(page: "PrayerStep", type: .textClipped, label: takbir):
            "H-34: the ArabicText takbir in Amiri; drawn in full in prayerstep_standing_bowing (PrayerStepTests)",
        KnownFalsePositive(page: "LessonHeader", type: .textClipped, label: "STAGE 3 · WORSHIP · LESSON 1 OF 9"):
            "tracked uppercase kicker; wraps without clipping at AX3 and AX5 (LessonHeaderTests)",
    ]

    private var seenFalsePositives: Set<KnownFalsePositive> = []

    /// Fails once per issue, naming the page, the section and the element, so a failure says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication, page: String, section: String) throws {
        try app.performAccessibilityAudit { issue in
            let key = KnownFalsePositive(page: page, type: issue.auditType, label: issue.element?.label ?? "")
            if Self.knownFalsePositives[key] != nil {
                self.seenFalsePositives.insert(key)
                return true
            }
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail("\(page) \(section): \(issue.compactDescription), \(element)")
            return true
        }
    }

    /// Waits until the page's first element holds the same frame for 0.25 s, so the audit never starts while the
    /// page is still moving. Scrolling is a programmatic jump with no animation and no inertia, so this is a
    /// guard rather than the fix: the fix is that the page cannot be moved by the audit (see CatalogPageView).
    @MainActor
    private func waitForPageToSettle(_ app: XCUIApplication, _ context: String) {
        let probe = app.scrollViews.firstMatch.descendants(matching: .any).firstMatch
        var previous = probe.frame
        let deadline = Date().addingTimeInterval(10)
        while Date() < deadline {
            Thread.sleep(forTimeInterval: 0.25)
            let current = probe.frame
            if current == previous { return }
            previous = current
        }
        XCTFail("\(context): the page never came to rest")
    }

    /// Audits the page at the top and again after each press of the toolbar's Next section button, which scrolls
    /// the next section of the page to the top of the visible area (CatalogPageView). Every section is in the
    /// accessibility tree the whole time, and a blank screen separates the sections, so each stands alone when
    /// it is audited. The page is at rest before each audit starts.
    @MainActor
    private func auditEverySection(_ app: XCUIApplication, page: String) throws {
        let next = app.buttons["catalogNextSection"]
        XCTAssertTrue(next.waitForExistence(timeout: 5), "\(page): no Next section button")
        let value = next.value as? String ?? ""
        let counts = value.components(separatedBy: " ").compactMap(Int.init)
        guard counts.count == 2, counts[0] == 1, counts[1] >= 1 else {
            return XCTFail("\(page): unreadable section value '\(value)'")
        }
        for index in 1...counts[1] {
            let label = "section \(index) of \(counts[1])"
            waitForPageToSettle(app, "\(page) \(label)")
            try audit(app, page: page, section: label)
            if index < counts[1] {
                waitForPageToSettle(app, "\(page) \(label), after the audit")
                next.tap()
                XCTAssertEqual(next.value as? String, "Section \(index + 1) of \(counts[1])", page)
            }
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
        let app = launchCatalog(extraArguments: ["-catalogAuditLayout"])
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        for page in Self.pages {
            let row = catalogRow(app, page)
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(page) row")
            row.tap()
            XCTAssertTrue(app.descendants(matching: .any)["catalogPage.\(page)"].waitForExistence(timeout: 5), page)
            try auditEverySection(app, page: page)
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
