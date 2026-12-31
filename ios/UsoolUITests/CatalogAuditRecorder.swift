import XCTest

enum AuditHarnessError: Error, CustomStringConvertible {
    case controlRowMissing
    var description: String { "the page's control row (catalogControls) is not in the accessibility tree" }
}

/// Where the audit is: one part of one section of one page at one text size.
struct AuditTarget: CustomStringConvertible {
    let page: String
    let section: Int
    let part: Int
    /// How many sections the page has.
    let sections: Int
    let size: String

    var description: String { "\(page) [\(size)] section \(section) part \(part)" }
}

/// Keeps what each section of the page being audited has shown the audit, and the findings set aside as wholly off
/// screen (H-42 e). Reset for every page and checked when the page's last part has been audited. The geometry and
/// the verdict are `AuditCoverage`'s, which is unit tested; this class only reads them off the screen.
@MainActor
final class CatalogAuditRecorder {
    private var coverages: [Int: AuditCoverage] = [:]
    /// Every finding set aside in this run, one line each, so a run can be read afterwards.
    private(set) var setAsideLog: Set<String> = []
    /// Elements the top edge of the visible area cuts, one line each. Planning information only: a cut element is
    /// not a failure. A finding on it is set aside and held to the coverage rule (H-42 e and h).
    private(set) var cutLog: Set<String> = []

    /// The section's elements as read before the audit, one line each, frames relative to the section. Kept so a
    /// page that moves during the audit can be told what moved (see `describeTree`).
    private(set) var treeBeforeAudit = ""

    /// The section's elements now, one line each, indented by depth, with frames relative to the section.
    func describeTree(_ section: XCUIElement) -> String {
        guard let root = try? section.snapshot() else { return "(the section could not be read)" }
        return describe(root, origin: root.frame, depth: 0)
    }

    private func describe(_ node: any XCUIElementSnapshot, origin: CGRect, depth: Int) -> String {
        let frame = node.frame.offsetBy(dx: -origin.minX, dy: -origin.minY)
        let line = String(repeating: "  ", count: depth) + "t\(node.elementType.rawValue) "
            + "'\(node.label.prefix(30).replacingOccurrences(of: "\n", with: " "))' \(frame)"
        return ([line] + node.children.map { describe($0, origin: origin, depth: depth + 1) }).joined(separator: "\n")
    }

    /// The visible area on an audit page: below the page's Back and Next section row, to the bottom of the window.
    /// The page hides the navigation bar, so the row (`catalogControls`) is the top edge. Throws if the row is not
    /// in the tree: a zero frame would make the whole window the visible area and pass the audit on false ground.
    func visibleArea(_ app: XCUIApplication) throws -> CGRect {
        let controls = app.otherElements["catalogControls"].firstMatch
        let frame = controls.exists ? controls.frame : nil
        return try Self.visibleArea(window: app.windows.firstMatch.frame, controls: frame)
    }

    /// The arithmetic of `visibleArea(_:)`, apart from the screen.
    nonisolated static func visibleArea(window: CGRect, controls: CGRect?) throws -> CGRect {
        guard let controls, controls.height > 0 else { throw AuditHarnessError.controlRowMissing }
        return CGRect(x: window.minX, y: controls.maxY, width: window.width, height: window.maxY - controls.maxY)
    }

    func screenshot(_ app: XCUIApplication, _ name: String) -> XCTAttachment {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        return attachment
    }

    func startPage() { coverages = [:] }

    /// Records the section's elements that lie wholly inside the visible area, read in one snapshot. These are the
    /// elements the audit judges as shown in this part.
    ///
    /// Also notes, in `cutLog`, the elements the visible area's top edge cuts in this part (see
    /// `elementsCutByTopEdge`). The page plans parts to start in a gap where it can, but an element taller than the
    /// area is always cut, and nothing in H-42 fails a part for a cut with no finding.
    func recordPart(_ target: AuditTarget, section: XCUIElement, visible: CGRect) throws {
        let root = try section.snapshot()
        treeBeforeAudit = describe(root, origin: root.frame, depth: 0)
        var untallNodes: [(any XCUIElementSnapshot)] = []
        var stack: [any XCUIElementSnapshot] = root.children
        while let next = stack.popLast() {
            if next.frame.height <= visible.height { untallNodes.append(next); stack += next.children }
        }
        for node in untallNodes
        where !CatalogAuditGeometry.elementsCutByTopEdge([node.frame], visible: visible).isEmpty {
            cutLog.insert(
                "\(target): t\(node.elementType.rawValue) '\(node.label.prefix(40))' \(node.frame) "
                    + "is cut by the top edge of the visible area (\(Int(visible.minY)))")
        }
        var found: [AuditElement] = []
        var queue: [any XCUIElementSnapshot] = [root]
        while let next = queue.popLast() {
            queue += next.children
            guard next.frame.height > 0, CatalogAuditGeometry.placement(of: next.frame, in: visible) == .whollyOnScreen
            else { continue }
            found.append(AuditElement(
                frame: next.frame, in: root.frame, type: next.elementType.rawValue, label: next.label
            ))
        }
        var coverage = coverages[target.section]
            ?? AuditCoverage(section: target.section, visibleHeight: visible.height)
        coverage.recordWhollyOnScreen(found, part: target.part)
        coverages[target.section] = coverage
    }

    /// Sets the finding aside and returns true when its element lies wholly outside the visible area in this part,
    /// or crosses an edge of it (H-42 e and h). One wholly on screen is not set aside and is judged as before.
    func setAsideIfOffScreen(
        _ issue: XCUIAccessibilityAuditIssue, target: AuditTarget, visible: CGRect, sectionFrame: CGRect
    ) -> Bool {
        guard let element = issue.element else { return false }
        let placement = CatalogAuditGeometry.placement(of: element.frame, in: visible)
        guard placement.isSetAside else { return false }
        let audited = AuditElement(
            frame: element.frame, in: sectionFrame, type: element.elementType.rawValue, label: element.label
        )
        coverages[target.section]?.setAside(
            audited, part: target.part, finding: issue.compactDescription, placement: placement)
        setAsideLog.insert("\(target.page) [\(target.size)] section \(target.section) part \(target.part), "
            + "\(placement): "
            + "\(issue.compactDescription), \(audited.summary); element \(element.frame), "
            + "section \(sectionFrame), visible area \(visible)")
        return true
    }

    /// One message for every finding set aside on this page whose element was never audited wholly on screen.
    func uncoveredFindings(page: String) -> [String] {
        let messages = coverages.keys.sorted().flatMap { coverages[$0]?.failures(page: page) ?? [] }
        coverages = [:]
        return messages
    }
}

/// Watches the section's frame across one audit. The frame read before it must equal the frame in the issue handler
/// and after the audit, and the section must be on screen each time: the last section of a page once read y 141 and
/// was audited at y 994 on a blank screen (the page's content shrank under the audit's Dynamic Type check and the
/// scroll view moved its offset; see AuditSectionsPage).
final class PageStillness {
    private let before: CGRect
    private let visible: CGRect
    private(set) var problems: [String] = []

    init(before: CGRect, visible: CGRect) {
        self.before = before
        self.visible = visible
    }

    func check(_ now: CGRect, when: String) {
        guard let problem = CatalogAuditGeometry.stillnessProblem(
            before: before, now: now, visible: visible, when: when
        ), !problems.contains(problem) else { return }
        problems.append(problem)
    }
}
