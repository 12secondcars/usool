import XCTest

/// Opens the debug component catalog (`-componentCatalog`) and runs the system accessibility audit on every
/// section of every component page. Only the findings Josh approved, in the sections he approved them for, are
/// allowed.
///
/// This class is a base and runs nothing itself. The audit runs as small subclasses, one for each shard of pages
/// (`CatalogAuditShards`) and text size (`CatalogAuditShardClasses.swift`), so parallel test workers can share the
/// work out. Each shard audits only its own pages, and checks only the approvals of those pages for staleness, so
/// every approval is still checked by exactly one shard.
class CatalogAuditTests: XCTestCase {
    private typealias TextSize = CatalogAuditTextSize

    /// Which shard of `CatalogAuditShards.shards` this class audits, counted from 0. The base has none.
    class var shard: Int { -1 }

    /// The text size this class audits at.
    class var size: CatalogAuditTextSize { .standard }

    /// The pages of this class's shard.
    class var pages: [String] {
        CatalogAuditShards.shards.indices.contains(shard) ? CatalogAuditShards.shards[shard] : []
    }

    /// The base runs no test: only the shard subclasses do.
    override class var defaultTestSuite: XCTestSuite {
        guard self != CatalogAuditTests.self else { return XCTestSuite(name: "the base runs nothing") }
        return super.defaultTestSuite
    }

    private func launchCatalog(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-componentCatalog"] + extraArguments
        app.launch()
        return app
    }

    private var seenFalsePositives: Set<Occurrence> = []
    private var seenExactExceptions: Set<ExactException> = []

    /// How many findings of each exact exception's site the audit in progress has reported. Reset before every audit
    /// attempt; a site over its cap in `CatalogAuditApprovals.maxFindings` fails the run.
    private var exactFindingCounts: [ExactException: Int] = [:]

    /// The most findings one audit reported at each exact exception's site over the run, kept with the run's logs so
    /// a cap can be checked against real data.
    private var peakExactFindings: [ExactException: Int] = [:]

    /// Whether the audit in progress has already kept the element tree for an unapproved finding.
    private var keptTreeForThisAudit = false

    /// Counts one more finding at an exact exception's site, and fails when the site is over its cap.
    private func countExactFinding(_ exact: ExactException) {
        exactFindingCounts[exact, default: 0] += 1
        peakExactFindings[exact] = max(peakExactFindings[exact] ?? 0, exactFindingCounts[exact] ?? 0)
        if let message = CatalogAuditApprovals.capExceededMessage(site: exact, count: exactFindingCounts[exact] ?? 0) {
            XCTFail(message)
        }
    }

    /// Keeps the page's accessibility element tree with the failure, once per audit. On CI a finding can name no
    /// element, and the tree is then the only thing to debug from. The xcresult carries it (lifetime keepAlways).
    @MainActor
    private func keepElementTree(_ app: XCUIApplication, _ target: AuditTarget) {
        guard !keptTreeForThisAudit else { return }
        keptTreeForThisAudit = true
        let attachment = XCTAttachment(string: app.debugDescription)
        attachment.name = "element tree at unapproved finding: \(target)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private let recorder = CatalogAuditRecorder()

    /// Every finding the system audit reported in this run, one line each, with what became of it. Read afterwards
    /// from the "all audit findings" attachment, so an approval can be checked against real data.
    private var findingLog: Set<String> = []

    private func log(_ issue: XCUIAccessibilityAuditIssue, _ target: AuditTarget, _ outcome: String) {
        let element = issue.element.map {
            "type \($0.elementType.rawValue) identifier '\($0.identifier)' label '\($0.label)' frame \($0.frame)"
        } ?? "no element"
        findingLog.insert(
            "\(target) | \(outcome) | audit type \(issue.auditType.rawValue) | \(element) | "
                + "compact '\(issue.compactDescription)' | detailed '\(issue.detailedDescription)'"
        )
    }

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

    /// What approved this finding, if anything, and notes it as seen: an exact exception or a known false positive.
    private func approvedOutcome(_ issue: XCUIAccessibilityAuditIssue, _ target: AuditTarget) -> String? {
        if let exact = CatalogAuditApprovals.approvedExactException(
            for: target, message: issue.detailedDescription, hasElement: issue.element != nil
        ) {
            seenExactExceptions.insert(exact)
            countExactFinding(exact)
            return "approved exact exception"
        }
        let key = KnownFalsePositive(page: target.page, type: issue.auditType, label: issue.element?.label ?? "")
        if CatalogAuditApprovals.knownFalsePositives[key]?.sections.contains(target.section) == true {
            seenFalsePositives.insert(Occurrence(finding: key, section: target.section))
            return "approved known false positive"
        }
        return nil
    }

    @MainActor
    private func runAudit(_ app: XCUIApplication, _ target: AuditTarget) throws {
        let (page, section, size) = (target.page, target.section, target.size)
        exactFindingCounts = [:]
        keptTreeForThisAudit = false
        let visible = try recorder.visibleArea(app)
        let sectionElement = app.descendants(matching: .any)["catalogSection.\(section)"]
        try recorder.recordPart(target, section: sectionElement, visible: visible)
        let sectionFrame = sectionElement.frame
        // The page must not move while the audit runs (see PageStillness).
        let stillness = PageStillness(before: sectionFrame, visible: visible)
        defer {
            stillness.check(sectionElement.frame, when: "after the audit")
            for problem in stillness.problems { XCTFail("\(target): \(problem)") }
            if !stillness.problems.isEmpty {
                let trees = [("before", recorder.treeBeforeAudit), ("after", recorder.describeTree(sectionElement))]
                for (name, tree) in trees {
                    let attachment = XCTAttachment(string: tree)
                    attachment.name = "\(target) section tree \(name) the audit"
                    attachment.lifetime = .keepAlways
                    add(attachment)
                }
            }
        }
        try app.performAccessibilityAudit { issue in
            stillness.check(sectionElement.frame, when: "during the audit")
            // A finding on an element wholly outside the visible area is judged against the bar's pixels, not the
            // element's own. It is set aside (H-42 e) and never counts as an approved finding. The section fails
            // unless the element is audited wholly on screen in another part (the recorder's uncoveredFindings).
            if self.recorder.setAsideIfOffScreen(issue, target: target, visible: visible, sectionFrame: sectionFrame) {
                self.log(issue, target, "set aside")
                let element = issue.element.map {
                    RecordedElement($0.elementType, identifier: $0.identifier, label: $0.label)
                }
                self.add(self.recorder.screenshot(app, "set aside: \(target) \(issue.compactDescription)"))
                // The site still produces its approved contrast finding, on an element recorded for it.
                let seen = CatalogAuditApprovals.exceptionSeen(
                    at: target, auditType: issue.auditType, element: element)
                self.seenExactExceptions.formUnion(seen.map { [$0] } ?? [])
                if let seen { self.countExactFinding(seen) }
                return true
            }
            if let outcome = self.approvedOutcome(issue, target) {
                self.log(issue, target, outcome)
                return true
            }
            self.log(issue, target, "FAILED")
            self.keepElementTree(app, target)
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
            // No settle here: the audit's own PageStillness check has just compared the section's frame after the
            // audit, and the next iteration settles the page again before it audits.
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

    @MainActor
    private func auditEveryPage(at size: TextSize, of pages: [String]) throws {
        let app = launchCatalog(extraArguments: ["-catalogAuditLayout"] + size.launchArguments)
        XCTAssertTrue(app.descendants(matching: .any)["componentCatalog"].waitForExistence(timeout: 10))
        // TEST_RUNNER_CATALOG_AUDIT_PAGES=UsoolText,Chip narrows a local run to those pages. Unset, every page runs.
        let only = ProcessInfo.processInfo.environment["CATALOG_AUDIT_PAGES"]?.split(separator: ",").map(String.init)
        for page in pages where only?.contains(page) ?? true {
            let row = CatalogList.row(app, page)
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
            let back = app.buttons["catalogBack"]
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
        checkStaleApprovals(size: size, pages: pages, only: only)
    }

    /// Fails when an approval of this shard's pages is no longer reported: exact exceptions at AX5, listed findings
    /// at the standard size. A run narrowed to some pages (`only`) cannot tell, so it checks nothing. Each page is
    /// in exactly one shard, so each approval is checked by exactly one shard.
    @MainActor
    private func checkStaleApprovals(size: TextSize, pages: [String], only: [String]?) {
        guard only == nil else { return }
        do {
            let staleExact = CatalogAuditApprovals.staleExactExceptions(seen: seenExactExceptions)
                .filter { pages.contains($0.page) && $0.size == size.rawValue }
                .map { "\($0.page) [\($0.size)] section \($0.section) part \($0.part): \($0.message)" }
                .sorted()
            XCTAssertTrue(
                staleExact.isEmpty, "approved exact exceptions no longer reported, remove them: \(staleExact)"
            )
        }
        // The approved findings were approved at the standard size; at larger sizes one may or may not recur.
        guard size == .standard else { return }
        let approved = CatalogAuditApprovals.knownFalsePositives.flatMap { finding, approval in
            approval.sections.map { Occurrence(finding: finding, section: $0) }
        }
        let stale = Set(approved).subtracting(seenFalsePositives)
            .filter { pages.contains($0.finding.page) }
            .map { "\($0.finding.page) section \($0.section) '\($0.finding.label)'" }
            .sorted()
        XCTAssertTrue(stale.isEmpty, "approved false positives no longer reported, remove them: \(stale)")
    }

    /// Audits this shard's pages at this class's text size. The subclasses inherit it; the base never runs it.
    @MainActor
    func testEveryPageOfTheShardPassesTheAccessibilityAudit() throws {
        try auditEveryPage(at: Self.size, of: Self.pages)
    }
}

extension CatalogAuditTests {
    /// The findings set aside as off screen, and the approved findings seen, kept with the run so it can be read.
    @MainActor
    private func attachRunLogs(size: TextSize) {
        let aside = "SET ASIDE AS OFF SCREEN [\(size.rawValue)]: \(recorder.setAsideLog.count)\n"
            + recorder.setAsideLog.sorted().joined(separator: "\n")
        let cut = "ELEMENTS CUT BY THE TOP EDGE [\(size.rawValue)]: \(recorder.cutLog.count)\n"
            + recorder.cutLog.sorted().joined(separator: "\n")
        let seen = "APPROVED FINDINGS SEEN [\(size.rawValue)]\n" + seenFalsePositives
            .map { "\($0.finding.page) section \($0.section) '\($0.finding.label)' type \($0.finding.type)" }
            .sorted().joined(separator: "\n")
        let exact = "APPROVED EXACT EXCEPTIONS SEEN [\(size.rawValue)]\n" + seenExactExceptions
            .map { "\($0.page) [\($0.size)] section \($0.section) part \($0.part): \($0.message)" }
            .sorted().joined(separator: "\n")
            + "\nMOST FINDINGS IN ONE AUDIT, WITH THE CAP\n" + peakExactFindings
            .map { site, peak in
                "\(site.page) [\(site.size)] section \(site.section) part \(site.part): \(peak) "
                    + "(cap \(CatalogAuditApprovals.maxFindings[site] ?? 0))"
            }
            .sorted().joined(separator: "\n")
        let all = "ALL AUDIT FINDINGS [\(size.rawValue)]: \(findingLog.count)\n"
            + findingLog.sorted().joined(separator: "\n")
        for (name, text) in [
            ("all audit findings", all),
            ("findings set aside as off screen", aside), ("elements cut by the top edge", cut),
            ("approved findings seen", seen),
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
    /// unaudited in silence. Fails unless the section is on screen below the page's control row: wholly, when it fits
    /// the visible area, and otherwise with its visible part filling the area (the page shows a taller section in
    /// parts, see AuditSectionsPage).
    @MainActor
    private func assertSectionIsOnScreen(_ app: XCUIApplication, page: String, section: Int) {
        let element = app.descendants(matching: .any)["catalogSection.\(section)"]
        guard element.exists else {
            return XCTFail("\(page) section \(section): the section is not in the accessibility tree")
        }
        guard let visible = try? recorder.visibleArea(app) else {
            return XCTFail("\(page) section \(section): \(AuditHarnessError.controlRowMissing)")
        }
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
}
