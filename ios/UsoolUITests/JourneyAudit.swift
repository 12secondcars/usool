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
    @MainActor
    func auditJourney(
        _ screen: String, lessonTitle: String? = nil, file: StaticString = #filePath, line: UInt = #line
    ) throws {
        // Every type in `.all` runs and every finding fails, in two passes, contrast first: on a page scrolled away
        // from the top the text clipping check lays the page out again and moves it (208 pt on the Prayer tab), and a
        // contrast check after it in the same pass read each element's colours at its old place.
        for type in [XCUIAccessibilityAuditType.contrast, XCUIAccessibilityAuditType.all.subtracting(.contrast)] {
            waitForScrollToRest()
            try performAccessibilityAudit(for: type) { issue in
                if self.isApprovedCap(issue) || self.isApprovedTitle(issue, lessonTitle) { return true }
                let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.frame)" }
                    ?? "no element"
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
