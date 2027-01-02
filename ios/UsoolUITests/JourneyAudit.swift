import XCTest

extension XCUIApplication {
    /// `performAccessibilityAudit` on a journey's screen once it has stopped moving, failing on every finding except
    /// those the catalog audit already records as Josh's decisions (`CatalogAuditFindings`), matched to the exact
    /// element:
    /// - a tab's own name inside its tab button, Dynamic Type (`tabLabelReason`, 03 §8: tab labels cap at AX1);
    /// - the "N" on the Qiblah mini card's dial and the N, E, S and W on the compass dial, Dynamic Type
    ///   (`qiblahLettersReason`, H-42 (c));
    /// - `lessonTitle`, the lesson header's title, "Text clipped" (`titlesReason`, H-42 (b): the title keeps the
    ///   prototype's line height and the snapshots show every glyph drawn in full at AX5).
    ///
    /// And those Josh approved for the journeys on 1 Jan 2027:
    /// - "Contrast failed" on an element the tab bar cuts, found by its frame reaching below the bar's top edge
    ///   (H-53: the audit samples the visible part against the bar);
    /// - what a screen names in `approved` (`JourneyException`).
    @MainActor
    func auditJourney(
        _ screen: String, lessonTitle: String? = nil, approved: [JourneyException] = [],
        file: StaticString = #filePath, line: UInt = #line
    ) throws {
        // Every type in `.all` runs and every finding fails, in two passes, contrast first: on a page scrolled away
        // from the top the text clipping check lays the page out again and moves it (208 pt on the Prayer tab), and a
        // contrast check after it in the same pass read each element's colours at its old place.
        for type in [XCUIAccessibilityAuditType.contrast, XCUIAccessibilityAuditType.all.subtracting(.contrast)] {
            waitForScrollToRest()
            try performAccessibilityAudit(for: type) { issue in
                if self.isApprovedCap(issue) || self.isApprovedTitle(issue, lessonTitle) || self.isCutByTheTabBar(issue)
                    || approved.contains(where: { $0.matches(issue) }) {
                    return true
                }
                let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" }
                    ?? "no element"
                // The page as the audit has it when it reports: its own checks can move a scrolled page (H-63).
                let shot = XCTAttachment(screenshot: self.screenshot())
                shot.name = "\(screen), finding: \(issue.compactDescription)"
                shot.lifetime = .keepAlways
                XCTContext.runActivity(named: shot.name ?? screen) { $0.add(shot) }
                let message = "\(screen): \(issue.compactDescription), \(element) | \(issue.detailedDescription)"
                XCTFail(message, file: file, line: line)
                return true
            }
        }
    }

    /// A swipe leaves the page gliding; waits until two screenshots a quarter of a second apart agree (at most 3 s), so
    /// the audit reads a page at rest.
    @MainActor
    private func waitForScrollToRest() {
        var last = screenshot().pngRepresentation
        for _ in 0..<12 {
            Thread.sleep(forTimeInterval: 0.25)
            let now = screenshot().pngRepresentation
            if now == last { return }
            last = now
        }
    }

    @MainActor
    private func isCutByTheTabBar(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        guard issue.auditType == .contrast, let element = issue.element else { return false }
        let bar = otherElements["usool.tabBar"]
        return bar.exists && element.frame.maxY > bar.frame.minY + 0.5
    }

    @MainActor
    private func isApprovedTitle(_ issue: XCUIAccessibilityAuditIssue, _ title: String?) -> Bool {
        guard let title, issue.auditType == .textClipped, let element = issue.element else { return false }
        return element.elementType == .staticText && element.label == title
    }

    @MainActor
    private func isApprovedCap(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        guard issue.auditType == .dynamicType, let element = issue.element, element.elementType == .staticText
        else { return false }
        let center = CGPoint(x: element.frame.midX, y: element.frame.midY)
        if ["Today", "Path", "Prayer", "Words", "Heart"].contains(element.label) {
            let tab = buttons.matching(
                NSPredicate(format: "label == %@ AND value BEGINSWITH %@", element.label, "Tab, ")
            ).firstMatch
            return tab.exists && tab.frame.contains(center)
        }
        if element.label == "N" {
            let card = buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Qiblah, ")).firstMatch
            if card.exists, card.frame.contains(center) { return true }
        }
        if ["N", "E", "S", "W"].contains(element.label) {
            let dial = descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Compass. "))
                .firstMatch
            return dial.exists && dial.frame.contains(center)
        }
        return false
    }
}

/// A finding Josh approved for one journey screen (1 Jan 2027), matched exactly. Each screen names its own.
enum JourneyException {
    /// "Text clipped" on the text or the button with exactly this label, proven whole by a wrap test: the nisab's
    /// per-gram line (H-50, NisabCardWrapTests), Circle's intro (H-55, CircleIntroWrapTests) and its "Find Friday
    /// prayer near me" (H-55, EmptyStateActionWrapTests), and the location prompt's "Choose a city instead" (H-59 (e),
    /// PermissionPromptWrapTests).
    case wholeText(String)
    /// "Potentially inaccessible text" with no element: the system's reset dialog (H-57 (b)), Words scrolled to a
    /// word, where a row stops under the status bar (H-60), and the same on the Prayer tab's bottom, Qiblah with no
    /// compass and Settings' Learning and Zakah (H-63, approved by Josh on 2 Jan 2027).
    case textWithNoElement
    /// "Text clipped" with no element: the 99 Names, where a row stops cut in half by the tab bar (H-53, approved by
    /// Josh on 1 Jan 2027 with the contrast finding on the same row).
    case clippedWithNoElement
    /// "Dynamic Type font sizes are partially unsupported" on a system dialog's own label with exactly this text: the
    /// reset confirm's title (H-57 (b), approved by Josh on 1 Jan 2027 with its no-element finding) and its message
    /// (H-62, approved by Josh on 1 Jan 2027).
    case systemDialogText(String)

    @MainActor
    func matches(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        switch self {
        case let .wholeText(label):
            guard issue.auditType == .textClipped, let element = issue.element else { return false }
            return [.staticText, .button].contains(element.elementType) && element.label == label
        case .textWithNoElement:
            return issue.element == nil && issue.compactDescription == "Potentially inaccessible text"
        case .clippedWithNoElement:
            return issue.element == nil && issue.auditType == .textClipped
        case let .systemDialogText(text):
            guard issue.auditType == .dynamicType, let element = issue.element else { return false }
            return element.elementType == .staticText && element.label == text
        }
    }
}
