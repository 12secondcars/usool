import SwiftUI
import Testing
@testable import UsoolUI

/// G2-75. The audit scrolls the page itself to reach an element that is off screen (a programmatic scroll ignores
/// `scrollDisabled`), and then judges sections that are not the one on screen. Only the current section is in the
/// accessibility tree, so there is nothing off screen to scroll to. Neither the hosted accessibility tree nor
/// `ViewProbe` can see into the page's `Group(subviews:)`, so the test pins the rule the page applies; the audit
/// run at AX5 shows the effect.
@MainActor
@Suite("AuditSectionsPage")
struct AuditSectionsPageTests {
    @Test func everySectionButTheCurrentOneIsHiddenFromAccessibility() {
        for current in 0..<4 {
            for index in 0..<4 {
                #expect(
                    AuditSectionsPage<EmptyView>.isHiddenFromAccessibility(index: index, current: current)
                        == (index != current)
                )
            }
        }
    }

    // MARK: The page's own controls

    /// The iOS 26 glass navigation bar animates for as long as it is on screen, and XCUITest waits for the app to
    /// idle after each tap on its buttons (about 2 s a tap). So the audit page has no navigation bar, and carries
    /// its Back and Next section buttons itself, in a thin row above the sections.
    @Test func theAuditPageHidesTheNavigationBar() {
        #expect(AuditSectionsPage<EmptyView>.hidesNavigationBar)
    }

    @Test func theControlRowHoldsLabelledBackAndNextButtonsOfAtLeast44Points() {
        let row = AuditControlRow(sectionValue: "Section 2 of 5", back: {}, next: {})
        let nodes = accessibilityNodes(of: row)
        let back = nodes.first { $0.label == "Back" }
        let next = nodes.first { $0.label == "Next section" }
        #expect(back != nil)
        #expect(next != nil)
        #expect(next?.value == "Section 2 of 5")
        for node in [back, next].compactMap({ $0 }) {
            #expect(node.frame.width >= 44 && node.frame.height >= 44, "\(node.label ?? "?") is \(node.frame)")
        }
        #expect(AuditControlRow.backIdentifier == "catalogBack")
        #expect(AuditControlRow.nextIdentifier == "catalogNextSection")
    }

    /// The identifiers in the hosted accessibility tree, containers included, with their frames. Before the fix the
    /// page's identifier replaced `catalogControls` (G2 audit harness had to take the first `catalogPage.*` element).
    @Test func theControlRowAndItsButtonsKeepTheirIdentifiersBesideThePageIdentifier() {
        let page = AuditSectionsPage(pageIdentifier: "catalogPage.Probe") {
            Text(verbatim: "One")
            Text(verbatim: "Two")
        }
        let found = AutomationFlag.whileEnabled { () -> [String: CGRect] in
            let (window, controller) = hostedController(page, width: 375, textSize: .standard)
            // Taking the page off the screen cancels its planning task, which would otherwise read the tree of
            // whatever test is running 0.8 s later.
            defer { window?.isHidden = true; window?.rootViewController = nil }
            controller.view.layoutIfNeeded()
            var result: [String: CGRect] = [:]
            var seen = Set<ObjectIdentifier>()
            collectIdentifiers(controller.view, into: &result, seen: &seen, depth: 0)
            return result
        }
        for id in ["catalogControls", "catalogBack", "catalogNextSection"] {
            #expect(found[id] != nil, "\(id) is missing; found \(found.keys.sorted())")
        }
        // A UIKit scroll view is not an accessibility element in a hosted view, so the page identifier on it is
        // checked in the running app's tree (CatalogAuditTests opens the page by it), not here.
    }

    private func collectIdentifiers(
        _ object: NSObject, into result: inout [String: CGRect], seen: inout Set<ObjectIdentifier>, depth: Int
    ) {
        guard depth < 40, seen.insert(ObjectIdentifier(object)).inserted, seen.count < 3000 else { return }
        if object.responds(to: Selector(("accessibilityIdentifier"))),
            let id = object.value(forKey: "accessibilityIdentifier") as? String, !id.isEmpty {
            let frame = object.accessibilityPath?.bounds ?? object.accessibilityFrame
            result[id] = result[id] ?? frame
        }
        var children: [NSObject] = []
        if let elements = object.accessibilityElements {
            children = elements.compactMap { $0 as? NSObject }
        } else if object.accessibilityElementCount() != NSNotFound, object.accessibilityElementCount() > 0 {
            children = (0..<object.accessibilityElementCount()).compactMap {
                object.accessibilityElement(at: $0) as? NSObject
            }
        } else if let view = object as? UIView {
            children = view.subviews
        }
        for child in children { collectIdentifiers(child, into: &result, seen: &seen, depth: depth + 1) }
    }

    // MARK: Where the parts of a tall section start

    /// Elements as (top, bottom) in the section's own coordinates.
    private func spans(_ pairs: [(CGFloat, CGFloat)]) -> [AuditPartPlan.Span] {
        pairs.map { AuditPartPlan.Span(top: $0.0, bottom: $0.1) }
    }

    /// An element is cut when a part's top edge falls inside it.
    private func cutElements(_ elements: [AuditPartPlan.Span], tops: [CGFloat]) -> [AuditPartPlan.Span] {
        elements.filter { element in tops.contains { $0 > element.top + 0.5 && $0 < element.bottom - 0.5 } }
    }

    @Test func aSectionThatFitsIsOnePartAtItsTop() {
        let plan = AuditPartPlan.tops(elements: spans([(0, 100), (120, 300)]), height: 700, viewport: 758)
        #expect(plan == [0])
    }

    @Test func noPartStartsInsideAnElementWhenThereIsAGapToStartAt() {
        // The SchoolDiffCard case: a 96 pt heading sat across the top edge of part 2.
        var pairs: [(CGFloat, CGFloat)] = []
        var edge: CGFloat = 44
        for _ in 0..<12 {
            pairs.append((edge, edge + 96))
            edge += 96 + 20
        }
        let elements = spans(pairs)
        // The page adds blank room (half a viewport) below a section shown in parts.
        let plan = AuditPartPlan.tops(elements: elements, height: edge + 200, viewport: 400)
        #expect(plan.count > 1)
        #expect(plan.first == 0)
        #expect(cutElements(elements, tops: plan).isEmpty)
    }

    @Test func everyElementIsWholeInSomePartAndPartsAdvance() {
        var pairs: [(CGFloat, CGFloat)] = []
        var edge: CGFloat = 44
        for index in 0..<15 {
            let height: CGFloat = index % 3 == 0 ? 150 : 60
            pairs.append((edge, edge + height))
            edge += height + 16
        }
        let elements = spans(pairs)
        let plan = AuditPartPlan.tops(elements: elements, height: edge + 30, viewport: 500)
        #expect(zip(plan, plan.dropFirst()).allSatisfy { $0 < $1 })
        for element in elements {
            #expect(plan.contains { element.top >= $0 && element.bottom <= $0 + 500 })
        }
    }

    @Test func theLastPartReachesTheEndOfTheContentAndNeverPastTheSectionsBottom() {
        let elements = spans([(44, 300), (316, 600), (616, 900), (916, 1200)])
        let plan = AuditPartPlan.tops(elements: elements, height: 1250, viewport: 500)
        #expect((plan.last ?? 0) + 500 >= 1200)
        #expect(plan.allSatisfy { $0 >= 0 && $0 <= 1250 - 500 })
    }

    @Test func anElementTallerThanTheViewportFallsBackToTheFixedStride() {
        // QuranBlock at AX5: one 782 pt element in a 758 pt area. No gap exists; the plan still ends and covers it.
        let elements = spans([(44, 826)])
        let plan = AuditPartPlan.tops(elements: elements, height: 880, viewport: 758)
        #expect(plan.first == 0)
        #expect((plan.last ?? 0) + 758 >= 826)
    }

    @Test func withNoElementsReadTheSectionIsStillCoveredByAFixedStride() {
        let plan = AuditPartPlan.tops(elements: [], height: 2000, viewport: 500)
        #expect(plan.first == 0)
        #expect((plan.last ?? 0) + 500 >= 2000)
        #expect(zip(plan, plan.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test func aPartStartsABreathingGapAboveTheElementItStartsAt() {
        let elements = spans([(44, 400), (500, 800), (820, 1100)])
        let plan = AuditPartPlan.tops(elements: elements, height: 1150, viewport: 700)
        // Part 2 starts in the gap above the element at 500, not flush with it.
        #expect(plan.count == 2)
        #expect(plan[1] < 500)
        #expect(plan[1] > 400)
    }

    // MARK: The scroll view starts below the visible area's top edge

    @Test func aPartPutsTheBoundaryItStartsAtOnTheVisibleAreasTopEdge() {
        // StageAccordion section 1 at AX5 (G2-78): the header ends at 379.67 and the text starts there, no gap. The
        // scroll view starts `rowAboveViewport` (1 pt) below the visible area's top, so an offset of 379.67 left
        // the header's last point inside the area, and the audit failed contrast with no element.
        let offset = AuditPartPlan.offset(forTop: 379.67, height: 1628, viewport: 723)
        let pointOnScreenRelativeToTheVisibleTop = 379.67 - offset + AuditPartPlan.rowAboveViewport
        #expect(pointOnScreenRelativeToTheVisibleTop == 0)
    }

    @Test func theFirstPartIsNotMoved() {
        #expect(AuditPartPlan.offset(forTop: 0, height: 1628, viewport: 723) == 0)
    }

    @Test func theOffsetNeverGoesPastTheSectionsEnd() {
        #expect(AuditPartPlan.offset(forTop: 905, height: 1628, viewport: 723) == 905)
        let last: CGFloat = 905
        #expect(AuditPartPlan.offset(forTop: last, height: 1628, viewport: 723) == last)
    }

    @Test func everyPlannedPartIsMovedByTheRowAndClampedAtTheEnd() {
        let plan = AuditPartPlan.tops(elements: spans([(44, 300), (300, 600), (600, 900), (900, 1200)]),
                                      height: 1250, viewport: 500)
        for top in plan {
            #expect(AuditPartPlan.offset(forTop: top, height: 1250, viewport: 500)
                == (top == 0 ? 0 : min(top + AuditPartPlan.rowAboveViewport, 1250 - 500)))
        }
    }
}
