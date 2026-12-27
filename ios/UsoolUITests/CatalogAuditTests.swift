import XCTest

/// Opens the debug component catalog (`-componentCatalog`) and runs the system accessibility audit on every
/// section of every component page. Only the findings Josh approved, in the sections he approved them for, are
/// allowed.
final class CatalogAuditTests: XCTestCase {
    /// The text sizes G2-22 audits at. Dynamic Type goes in through the launch argument the system reads for an
    /// app; Reduce Motion is on for all three.
    private enum TextSize: String, CaseIterable {
        case standard, accessibility3, accessibility5

        var launchArguments: [String] {
            let reduceMotion = ["-UIAccessibilityReduceMotionEnabled", "YES"]
            switch self {
            case .standard: return reduceMotion
            case .accessibility3:
                return ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] + reduceMotion
            case .accessibility5:
                return ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
                    + reduceMotion
            }
        }
    }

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
    /// pages on 10 Dec 2026 (H-34). Each entry is exact (page, issue type, element label), names the sections
    /// of its page where the finding occurs, and has its reason. Nothing else may be ignored: the same finding
    /// in another section fails, and so does a listed section where it stops occurring. The list only grows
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

    private struct Approval {
        /// Sections of the page, counted from 1 as the Next section button counts them.
        let sections: Set<Int>
        let reason: String

        init(sections: Set<Int>, _ reason: String) {
            self.sections = sections
            self.reason = reason
        }
    }

    /// One approved finding in one section.
    private struct Occurrence: Hashable {
        let finding: KnownFalsePositive
        let section: Int
    }

    /// The UsoolTabBar page shows six tab bars, one per section, and each draws all five labels.
    private static let tabBarSections: Set<Int> = [1, 2, 3, 4, 5, 6]

    private static let tabLabelReason =
        "03 §8: tab labels cap at AX1 and show the Large Content Viewer on long press (Apple's tab bar guidance)"

    /// The takbir as the audit reports it: the label of `PreviewSamples.takbir` in UsoolUI.
    private static let takbir = "ٱللَّهُ أَكْبَرُ"

    private static let knownFalsePositives: [KnownFalsePositive: Approval] = [
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Today"):
            Approval(sections: tabBarSections, tabLabelReason),
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Path"):
            Approval(sections: tabBarSections, tabLabelReason),
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Prayer"):
            Approval(sections: tabBarSections, tabLabelReason),
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Words"):
            Approval(sections: tabBarSections, tabLabelReason),
        KnownFalsePositive(page: "UsoolTabBar", type: .dynamicType, label: "Heart"):
            Approval(sections: tabBarSections, tabLabelReason),
        KnownFalsePositive(page: "ArabicText", type: .textClipped, label: takbir): Approval(
            sections: [3],
            "Amiri shapes the takbir with the Allah ligature; it wraps without clipping at AX5 (ArabicTextTests)"
        ),
        KnownFalsePositive(page: "PhraseBlock", type: .textClipped, label: takbir): Approval(
            sections: [3],
            "H-34: the ArabicText takbir in Amiri; drawn in full in phraseblock_short_default (PhraseBlockTests)"
        ),
        KnownFalsePositive(page: "PrayerStep", type: .textClipped, label: takbir): Approval(
            sections: [1, 2],
            "H-34: the ArabicText takbir in Amiri; drawn in full in prayerstep_standing_bowing (PrayerStepTests)"
        ),
        KnownFalsePositive(page: "LessonHeader", type: .textClipped, label: "STAGE 3 · WORSHIP · LESSON 1 OF 9"):
            Approval(
                sections: [2],
                "tracked uppercase kicker; wraps without clipping at AX3 and AX5 (LessonHeaderTests)"
            ),
    ]

    private var seenFalsePositives: Set<Occurrence> = []

    /// Fails once per issue, naming the page, the section and the element, so a failure says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication, page: String, section: Int, of count: Int, size: TextSize) throws {
        // The system gives each audit a fixed time. On a busy machine it can run out before it finds anything, and
        // then it says so ("Audit failed to complete in time", code -56). That is not a finding, so the same
        // audit runs again, twice at most. Every issue it does find fails the test, whatever the attempt.
        for attempt in 1...3 {
            do {
                return try runAudit(app, page: page, section: section, of: count, size: size)
            } catch let error as NSError where error.code == -56 && attempt < 3 {
                waitForPageToSettle(app, "\(page) section \(section), before audit attempt \(attempt + 1)")
            }
        }
    }

    @MainActor
    private func runAudit(_ app: XCUIApplication, page: String, section: Int, of count: Int, size: TextSize) throws {
        try app.performAccessibilityAudit { issue in
            let key = KnownFalsePositive(page: page, type: issue.auditType, label: issue.element?.label ?? "")
            if Self.knownFalsePositives[key]?.sections.contains(section) == true {
                self.seenFalsePositives.insert(Occurrence(finding: key, section: section))
                return true
            }
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail("\(page) [\(size.rawValue)] section \(section) of \(count): \(issue.compactDescription), \(element)")
            return true
        }
    }

    /// The audit only checks what is on screen. So a section the Next section button did not bring up would go
    /// unaudited in silence. Fails unless the section is on screen below the navigation bar: wholly, when it fits
    /// the visible area, and otherwise with its visible part filling the area (the page shows a taller section in
    /// parts, see AuditSectionsPage).
    @MainActor
    private func assertSectionIsOnScreen(_ app: XCUIApplication, page: String, section: Int) {
        let element = app.descendants(matching: .any)["catalogSection.\(section)"]
        guard element.exists else {
            return XCTFail("\(page) section \(section): the section is not in the accessibility tree")
        }
        let bar = app.navigationBars.firstMatch.frame
        let window = app.windows.firstMatch.frame
        let visible = CGRect(x: window.minX, y: bar.maxY, width: window.width, height: window.maxY - bar.maxY)
        let area = visible.insetBy(dx: -1, dy: -1)
        if element.frame.height <= visible.height {
            XCTAssertTrue(
                area.contains(element.frame),
                "\(page) section \(section): \(element.frame) is not wholly inside the visible area \(visible)"
            )
        } else {
            let shown = element.frame.intersection(visible)
            XCTAssertGreaterThanOrEqual(
                shown.height, visible.height * 0.9,
                "\(page) section \(section): \(element.frame) does not fill the visible area \(visible)"
            )
        }
    }

    /// Waits until the page's first element holds the same frame for 0.25 s, so the audit never starts while the
    /// page is still moving. Scrolling is a programmatic jump with no animation and no inertia, so this is a
    /// guard rather than the fix: the fix is that the page cannot be moved by the audit (see AuditSectionsPage).
    @MainActor
    private func waitForPageToSettle(_ app: XCUIApplication, _ context: String) {
        let probe = app.scrollViews.firstMatch.descendants(matching: .any).firstMatch
        var previous = probe.frame
        let deadline = Date().addingTimeInterval(20)
        while Date() < deadline {
            Thread.sleep(forTimeInterval: 0.25)
            let current = probe.frame
            if current == previous { return }
            previous = current
        }
        XCTFail("\(context): the page never came to rest")
    }

    /// Where the Next section button says the page is: section s of S, and part p of P when the section is shown
    /// in parts. Read from its value, "Section 4 of 13" or "Section 4 of 13, part 2 of 3".
    private struct Position: Equatable {
        let section: Int
        let sections: Int
        let part: Int
        let parts: Int

        init?(_ value: String) {
            let numbers = value.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap(Int.init)
            switch numbers.count {
            case 2: (section, sections, part, parts) = (numbers[0], numbers[1], 1, 1)
            case 4: (section, sections, part, parts) = (numbers[0], numbers[1], numbers[2], numbers[3])
            default: return nil
            }
        }

        var isLast: Bool { section == sections && part == parts }
    }

    /// Audits the page at the top and again after each press of the toolbar's Next section button, which jumps to
    /// the next section of the page, or the next part of a section taller than the screen (AuditSectionsPage).
    /// Every section is in the accessibility tree the whole time, and a blank screen separates the sections, so
    /// each stands alone when it is audited. The page is at rest and the section is on screen before each audit
    /// starts. Each audit is one section, or one part of one, so none runs long enough to time out.
    @MainActor
    private func auditEverySection(_ app: XCUIApplication, page: String, size: TextSize) throws {
        let next = app.buttons["catalogNextSection"]
        XCTAssertTrue(next.waitForExistence(timeout: 10), "\(page): no Next section button")
        guard var position = Position(next.value as? String ?? ""), position.section == 1, position.part == 1 else {
            return XCTFail("\(page): unreadable section value '\(next.value as? String ?? "")'")
        }
        // A section's parts are read after the first jump to it, so the count for the whole page grows as it goes.
        var guardCount = 0
        while guardCount < 200 {
            guardCount += 1
            let label = "section \(position.section) of \(position.sections), part \(position.part) of \(position.parts)"
            waitForPageToSettle(app, "\(page) \(label)")
            assertSectionIsOnScreen(app, page: page, section: position.section)
            try audit(app, page: page, section: position.section, of: position.sections, size: size)
            if position.isLast { return }
            waitForPageToSettle(app, "\(page) \(label), after the audit")
            let before = next.value as? String ?? ""
            // A tap on a machine this busy can be lost. Press again if the value has not moved, and then check
            // that the page moved exactly one step, so a double press can never skip a section unseen.
            var moved = false
            for _ in 1...3 where !moved {
                next.tap()
                let expectation = XCTNSPredicateExpectation(
                    predicate: NSPredicate(format: "value != %@", before), object: next
                )
                moved = XCTWaiter().wait(for: [expectation], timeout: 10) == .completed
            }
            XCTAssertTrue(moved, "\(page): the page did not move after \(label)")
            guard let arrived = Position(next.value as? String ?? "") else {
                return XCTFail("\(page): unreadable section value after \(label)")
            }
            let isNextStep = arrived.section == position.section && arrived.part == position.part + 1
                || arrived.section == position.section + 1 && arrived.part == 1
            XCTAssertTrue(isNextStep, "\(page): moved from \(label) to section \(arrived.section) part \(arrived.part)")
            position = arrived
        }
        XCTFail("\(page): the Next section button never reached the last section")
    }

    /// The pages are read from the catalog itself, so a new page is audited with no edit here. This test proves
    /// the reading works: it finds the catalog's rows and finds no row twice.
    @MainActor
    func testCatalogListsEveryComponent() {
        let app = launchCatalog()
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        let pages = catalogPagesFromTopToBottom(app)
        XCTAssertGreaterThanOrEqual(pages.count, 81, "the catalog list read short: \(pages)")
        XCTAssertEqual(Set(pages).count, pages.count, "a catalog row was read twice: \(pages)")
    }

    /// Every row the catalog list shows, in order, read while scrolling from the top until two swipes bring
    /// nothing new.
    @MainActor
    private func catalogPagesFromTopToBottom(_ app: XCUIApplication) -> [String] {
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "catalog."))
        var ordered: [String] = []
        var swipesWithNothingNew = 0
        while swipesWithNothingNew < 2 {
            let visible = rows.allElementsBoundByIndex
                .sorted { $0.frame.minY < $1.frame.minY }
                .map { String($0.identifier.dropFirst("catalog.".count)) }
            let new = visible.filter { !ordered.contains($0) }
            swipesWithNothingNew = new.isEmpty ? swipesWithNothingNew + 1 : 0
            ordered += new
            app.swipeUp()
        }
        // A swipe can carry a row past the screen. Reading back up catches any row the way down missed.
        var up = 0
        while up < 2 {
            let visible = rows.allElementsBoundByIndex
                .sorted { $0.frame.minY < $1.frame.minY }
                .map { String($0.identifier.dropFirst("catalog.".count)) }
            let missed = visible.filter { !ordered.contains($0) }
            up = missed.isEmpty ? up + 1 : 0
            for page in missed { ordered.append(page) }
            app.swipeDown()
        }
        return ordered
    }

    @MainActor
    private func auditEveryPage(at size: TextSize) throws {
        let app = launchCatalog(extraArguments: ["-catalogAuditLayout"] + size.launchArguments)
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        let pages = catalogPagesFromTopToBottom(app)
        XCTAssertGreaterThanOrEqual(pages.count, 81, "the catalog list read short: \(pages)")
        // TEST_RUNNER_CATALOG_AUDIT_PAGES=UsoolText,Chip narrows a local run to those pages. Unset, every page runs.
        let only = ProcessInfo.processInfo.environment["CATALOG_AUDIT_PAGES"]?.split(separator: ",").map(String.init)
        for page in pages where only?.contains(page) ?? true {
            let row = catalogRow(app, page)
            XCTAssertTrue(row.waitForExistence(timeout: 5), "\(page) row")
            row.tap()
            XCTAssertTrue(app.descendants(matching: .any)["catalogPage.\(page)"].waitForExistence(timeout: 5), page)
            try auditEverySection(app, page: page, size: size)
            // The bar also holds the Next section button, so name the back button by what it is not.
            let back = app.navigationBars.buttons.matching(
                NSPredicate(format: "identifier != %@", "catalogNextSection")
            ).firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: 5), "\(page): no back button")
            let pageView = app.descendants(matching: .any)["catalogPage.\(page)"]
            for _ in 1...3 where pageView.exists {
                back.tap()
                _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(
                    predicate: NSPredicate(format: "exists == false"), object: pageView
                )], timeout: 5)
            }
        }
        // The approved findings were approved at the standard size; at larger sizes one may or may not recur.
        guard size == .standard, only == nil else { return }
        let approved = Self.knownFalsePositives.flatMap { finding, approval in
            approval.sections.map { Occurrence(finding: finding, section: $0) }
        }
        let stale = Set(approved).subtracting(seenFalsePositives)
            .map { "\($0.finding.page) section \($0.section) '\($0.finding.label)'" }
            .sorted()
        XCTAssertTrue(stale.isEmpty, "approved false positives no longer reported, remove them: \(stale)")
    }

    @MainActor
    func testEveryCatalogPagePassesTheAccessibilityAudit() throws {
        try auditEveryPage(at: .standard)
    }

    @MainActor
    func testEveryCatalogPagePassesTheAccessibilityAuditAtAX3() throws {
        try auditEveryPage(at: .accessibility3)
    }

    @MainActor
    func testEveryCatalogPagePassesTheAccessibilityAuditAtAX5() throws {
        try auditEveryPage(at: .accessibility5)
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
