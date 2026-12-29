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

    private func launchCatalog(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-componentCatalog"] + extraArguments
        app.launch()
        return app
    }

    private var seenFalsePositives: Set<Occurrence> = []
    private var seenExactExceptions: Set<ExactException> = []

    private let recorder = CatalogAuditRecorder()

    /// Fails once per issue, naming the page, the section and the element, so a failure says what to fix.
    @MainActor
    private func audit(_ app: XCUIApplication, _ target: AuditTarget) throws {
        let (page, section) = (target.page, target.section)
        // The system gives each audit a fixed time. On a busy machine it can run out before it finds anything, and
        // then it says so ("Audit failed to complete in time", code -56). That is not a finding, so the same
        // audit runs again, twice at most. Every issue it does find fails the test, whatever the attempt.
        for attempt in 1...3 {
            do {
                return try runAudit(app, target)
            } catch let error as NSError where error.code == -56 && attempt < 3 {
                waitForPageToSettle(app, "\(page) section \(section), before audit attempt \(attempt + 1)")
            } catch {
                // Out of attempts, or an error that is not a time-out. Say so and go on to the next section, so one
                // section the system could not finish never hides every page after it.
                return XCTFail(
                    "\(page) [\(target.size)] section \(section) of \(target.sections): the audit did not run: \(error)"
                )
            }
        }
    }

    @MainActor
    private func runAudit(_ app: XCUIApplication, _ target: AuditTarget) throws {
        let (page, section, size) = (target.page, target.section, target.size)
        let visible = recorder.visibleArea(app)
        let sectionElement = app.descendants(matching: .any)["catalogSection.\(section)"]
        for cut in try recorder.recordPart(target, section: sectionElement, visible: visible) {
            XCTFail("\(target): the part starts inside an element: \(cut)")
        }
        let sectionFrame = sectionElement.frame
        // The page must not move while the audit runs (see PageStillness).
        let stillness = PageStillness(before: sectionFrame, visible: visible)
        defer {
            stillness.check(sectionElement.frame, when: "after the audit")
            for problem in stillness.problems { XCTFail("\(target): \(problem)") }
        }
        try app.performAccessibilityAudit { issue in
            stillness.check(sectionElement.frame, when: "during the audit")
            // A finding on an element wholly outside the visible area is judged against the bar's pixels, not the
            // element's own. It is set aside (H-42 e) and never counts as an approved finding. The section fails
            // unless the element is audited wholly on screen in another part (the recorder's uncoveredFindings).
            if self.recorder.setAsideIfOffScreen(issue, target: target, visible: visible, sectionFrame: sectionFrame) {
                self.add(self.recorder.screenshot(app, "set aside: \(target) \(issue.compactDescription)"))
                return true
            }
            let exact = ExactException(
                page: page, size: size, section: section, part: target.part, message: issue.detailedDescription
            )
            if issue.element == nil, CatalogAuditApprovals.exactExceptions[exact] != nil {
                self.seenExactExceptions.insert(exact)
                return true
            }
            let key = KnownFalsePositive(page: page, type: issue.auditType, label: issue.element?.label ?? "")
            if CatalogAuditApprovals.knownFalsePositives[key]?.sections.contains(section) == true {
                self.seenFalsePositives.insert(Occurrence(finding: key, section: section))
                return true
            }
            // The screen as the audit saw it, kept with the failure so a finding can be looked at, not guessed at.
            let position = app.buttons["catalogNextSection"].value as? String ?? "?"
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = "\(page) [\(size)] \(position): \(issue.compactDescription)"
            attachment.lifetime = .keepAlways
            self.add(attachment)
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" } ?? "no element"
            XCTFail(
                "\(page) [\(size)] section \(section) of \(target.sections) (\(position)): "
                    + "\(issue.compactDescription), \(element)"
                    + " | \(issue.detailedDescription)"
            )
            return true
        }
    }

    /// Waits until the page's first element holds the same frame for 0.25 s, so the audit never starts while the
    /// page is still moving. Scrolling is a programmatic jump with no animation and no inertia, so this is a
    /// guard rather than the fix: the fix is that the page cannot be moved by the audit (see AuditSectionsPage).
    @MainActor
    private func waitForPageToSettle(_ app: XCUIApplication, _ context: String) {
        let probe = app.scrollViews.firstMatch.descendants(matching: .any).firstMatch
        // The frame, or an empty one while the section is not in the tree (the page swaps which section is exposed).
        let frame = { probe.exists ? probe.frame : CGRect.zero }
        var previous = frame()
        let deadline = Date().addingTimeInterval(20)
        while Date() < deadline {
            Thread.sleep(forTimeInterval: 0.25)
            let current = frame()
            if current == previous, current != .zero { return }
            previous = current
        }
        XCTFail("\(context): the page never came to rest")
    }

    /// Audits the page at the top and again after each press of the toolbar's Next section button, which jumps to
    /// the next section of the page, or the next part of a section taller than the screen (AuditSectionsPage).
    /// Only the current section is in the accessibility tree (the audit scrolls to an off-screen element itself and
    /// would judge sections that are not the one shown), and a blank screen separates the sections, so each stands
    /// alone when it is audited. The page is at rest and the section is on screen before each audit
    /// starts. Each audit is one section, or one part of one, so none runs long enough to time out.
    @MainActor
    private func auditEverySection(_ app: XCUIApplication, page: String, size: TextSize) throws {
        let next = app.buttons["catalogNextSection"]
        guard next.waitForExistence(timeout: 10) else { return XCTFail("\(page): no Next section button") }
        recorder.startPage()
        defer { for message in recorder.uncoveredFindings(page: page) { XCTFail(message) } }
        // The page says "Preparing" until it has read its own tree and planned where each section's parts start.
        let prepared = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value != %@", "Preparing"), object: next
        )
        _ = XCTWaiter().wait(for: [prepared], timeout: 20)
        guard var position = Position(next.value as? String ?? ""), position.section == 1, position.part == 1 else {
            return XCTFail("\(page): unreadable section value '\(next.value as? String ?? "")'")
        }
        // A section's parts are read after the first jump to it, so the count for the whole page grows as it goes.
        var guardCount = 0
        while guardCount < 200 {
            guardCount += 1
            let label = "section \(position.section) of \(position.sections), "
                + "part \(position.part) of \(position.parts)"
            waitForPageToSettle(app, "\(page) \(label)")
            assertSectionIsOnScreen(app, page: page, section: position.section)
            assertNextSectionIsNotExposed(app, page: page, position: position)
            try audit(app, AuditTarget(
                page: page, section: position.section, part: position.part, sections: position.sections,
                size: size.rawValue
            ))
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
            guard row.waitForExistence(timeout: 5) else {
                XCTFail("\(page): the row is not in the list")
                continue
            }
            // A tap on a row at the edge of the list can be lost; tap again before calling the page unopened.
            let opened = app.descendants(matching: .any)["catalogPage.\(page)"]
            for _ in 1...3 where !opened.exists {
                row.tap()
                _ = opened.waitForExistence(timeout: 5)
            }
            guard opened.exists else {
                XCTFail("\(page): the page did not open")
                continue
            }
            try auditEverySection(app, page: page, size: size)
            // The bar also holds the Next section button, so name the back button by what it is not.
            let back = app.navigationBars.buttons.matching(
                NSPredicate(format: "identifier != %@", "catalogNextSection")
            ).firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: 5), "\(page): no back button")
            let pageView = app.descendants(matching: .any)["catalogPage.\(page)"]
            for _ in 1...3 where pageView.exists {
                back.tap()
                let gone = XCTNSPredicateExpectation(
                    predicate: NSPredicate(format: "exists == false"), object: pageView
                )
                _ = XCTWaiter().wait(for: [gone], timeout: 5)
            }
        }
        attachRunLogs(size: size)
        if size == .accessibility5, only == nil {
            let staleExact = Set(CatalogAuditApprovals.exactExceptions.keys).subtracting(seenExactExceptions)
                .map { "\($0.page) [\($0.size)] section \($0.section) part \($0.part): \($0.message)" }
                .sorted()
            XCTAssertTrue(
                staleExact.isEmpty, "approved exact exceptions no longer reported, remove them: \(staleExact)"
            )
        }
        // The approved findings were approved at the standard size; at larger sizes one may or may not recur.
        guard size == .standard, only == nil else { return }
        let approved = CatalogAuditApprovals.knownFalsePositives.flatMap { finding, approval in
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
}

extension CatalogAuditTests {
    /// The findings set aside as off screen, and the approved findings seen, kept with the run so it can be read.
    @MainActor
    private func attachRunLogs(size: TextSize) {
        let aside = "SET ASIDE AS OFF SCREEN [\(size.rawValue)]: \(recorder.setAsideLog.count)\n"
            + recorder.setAsideLog.sorted().joined(separator: "\n")
        let seen = "APPROVED FINDINGS SEEN [\(size.rawValue)]\n" + seenFalsePositives
            .map { "\($0.finding.page) section \($0.section) '\($0.finding.label)' type \($0.finding.type)" }
            .sorted().joined(separator: "\n")
        let exact = "APPROVED EXACT EXCEPTIONS SEEN [\(size.rawValue)]\n" + seenExactExceptions
            .map { "\($0.page) [\($0.size)] section \($0.section) part \($0.part): \($0.message)" }
            .sorted().joined(separator: "\n")
        for (name, text) in [
            ("findings set aside as off screen", aside), ("approved findings seen", seen),
            ("approved exact exceptions seen", exact),
        ] {
            NSLog("%@", text)
            let attachment = XCTAttachment(string: text)
            attachment.name = "\(name) [\(size.rawValue)]"
            attachment.lifetime = .keepAlways
            add(attachment)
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
        let next = app.buttons["catalogNextSection"]
        let position = Position(next.value as? String ?? "")
        if position.map(CatalogAuditGeometry.mustBeWhollyInside) ?? (element.frame.height <= visible.height) {
            XCTAssertTrue(
                area.contains(element.frame),
                "\(page) section \(section): \(element.frame) is not wholly inside the visible area \(visible)"
            )
        } else if let position {
            XCTAssertTrue(
                CatalogAuditGeometry.partIsShown(frame: element.frame, visible: visible, position: position),
                "\(page) section \(section): \(element.frame) is not shown as its part says in \(visible)"
            )
        } else {
            XCTFail("\(page) section \(section): the Next section button's value is unreadable")
        }
    }

    /// While section n is current, section n + 1 must not be in the accessibility tree. This pins the page's rule
    /// that only the current section is exposed: if it were, the audit would scroll to it and judge it as part of
    /// section n.
    @MainActor
    private func assertNextSectionIsNotExposed(_ app: XCUIApplication, page: String, position: Position) {
        guard position.section < position.sections else { return }
        let following = app.descendants(matching: .any)["catalogSection.\(position.section + 1)"]
        XCTAssertFalse(
            following.exists,
            "\(page) section \(position.section): section \(position.section + 1) is in the accessibility tree"
        )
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
        var passesUp = 0
        while passesUp < 2 {
            let visible = rows.allElementsBoundByIndex
                .sorted { $0.frame.minY < $1.frame.minY }
                .map { String($0.identifier.dropFirst("catalog.".count)) }
            let missed = visible.filter { !ordered.contains($0) }
            passesUp = missed.isEmpty ? passesUp + 1 : 0
            for page in missed { ordered.append(page) }
            app.swipeDown()
        }
        return ordered
    }

    /// The catalog list is longer than one screen (at AX5 each row is as tall as three), so a row below the fold is
    /// not in the accessibility tree until the list scrolls to it. Scrolls the list (never taps) until the row
    /// exists, down first, as the pages are visited in list order, then back up. Then brings the row wholly into
    /// view with small slow drags: a row that only touches the bottom edge is "hittable" to XCUITest, yet a tap at
    /// its centre lands below the screen and opens nothing (PrayerStructureTable at AX5, y 873.7 of 874).
    @MainActor
    private func catalogRow(_ app: XCUIApplication, _ page: String) -> XCUIElement {
        let row = app.buttons["catalog.\(page)"]
        var swipes = 0
        while !row.exists && swipes < 60 {
            app.swipeUp()
            swipes += 1
        }
        swipes = 0
        while !row.exists && swipes < 120 {
            app.swipeDown()
            swipes += 1
        }
        guard row.exists else { return row }
        let window = app.windows.firstMatch.frame
        let barBottom = app.navigationBars.firstMatch.frame.maxY
        let visible = CGRect(x: window.minX, y: barBottom, width: window.width, height: window.maxY - barBottom)
        for _ in 1...8 {
            let drag = CatalogAuditGeometry.dragToReach(row: row.frame, visible: visible)
            if drag == 0 { break }
            let step = max(-visible.height * 0.6, min(visible.height * 0.6, drag))
            let point = { (offsetY: CGFloat) in
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: offsetY / window.height))
            }
            point(visible.midY + step / 2).press(
                forDuration: 0.05, thenDragTo: point(visible.midY - step / 2),
                withVelocity: .slow, thenHoldForDuration: 0.3
            )
            Thread.sleep(forTimeInterval: 0.4)
        }
        return row
    }
}
