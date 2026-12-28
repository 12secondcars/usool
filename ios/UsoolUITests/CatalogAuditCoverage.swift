import XCTest

/// Where an element lies against the visible area of the screen in one part of a section.
enum Placement: Equatable {
    case whollyOnScreen, whollyAbove, whollyBelow, straddling

    /// Whether a finding on an element placed so is set aside, on condition of coverage (H-42 e and h): the
    /// element is wholly off screen or crosses an edge of the visible area.
    var isSetAside: Bool { self != .whollyOnScreen }
}

extension CatalogAuditGeometry {
    /// A point to spare on each side, as `assertSectionIsOnScreen` allows.
    static let areaTolerance: CGFloat = 1

    /// Where `frame` lies against `visible`, vertically. An element that only touches an edge is wholly outside:
    /// none of it is drawn in the area. An element with any part of it in the area, and any part outside, is
    /// straddling, and the audit judges it as it is shown.
    static func placement(of frame: CGRect, in visible: CGRect) -> Placement {
        if frame.maxY <= visible.minY { return .whollyAbove }
        if frame.minY >= visible.maxY { return .whollyBelow }
        if frame.minY >= visible.minY - areaTolerance && frame.maxY <= visible.maxY + areaTolerance {
            return .whollyOnScreen
        }
        return .straddling
    }
}

/// An element of a section as the audit harness remembers it. Its identity is where it sits in its section (so a
/// scroll position does not matter), its type and its label, so an element with an empty label is told apart from
/// another by frame and type.
struct AuditElement: Equatable {
    /// The frame relative to the section's own origin.
    let relativeFrame: CGRect
    let type: UInt
    let label: String

    init(frame: CGRect, in section: CGRect, type: UInt, label: String) {
        self.relativeFrame = frame.offsetBy(dx: -section.minX, dy: -section.minY)
        self.type = type
        self.label = label
    }

    /// Frames read in different parts differ by rounding, so they match within a point.
    static func == (lhs: AuditElement, rhs: AuditElement) -> Bool {
        let near = { (lhsValue: CGFloat, rhsValue: CGFloat) in
            abs(lhsValue - rhsValue) <= CatalogAuditGeometry.areaTolerance
        }
        let (left, right) = (lhs.relativeFrame, rhs.relativeFrame)
        return lhs.type == rhs.type && lhs.label == rhs.label
            && near(left.minX, right.minX) && near(left.minY, right.minY)
            && near(left.width, right.width) && near(left.height, right.height)
    }

    var summary: String {
        "'\(label)' (element type \(type)) at y \(Int(relativeFrame.minY.rounded())) in the section, "
            + "height \(Int(relativeFrame.height.rounded()))"
    }
}

/// What one section of one page has shown the audit (H-42 e). Apple's audit also judges an element scrolled wholly
/// out of the visible area. Such a finding is set aside, but only on this condition: the same element was audited
/// wholly on screen in another part of the section. `failures` names every set-aside element for which that did
/// not happen, so nothing visible goes unjudged. An element taller than the area can never be wholly on screen,
/// so it never has coverage and is always reported.
struct AuditCoverage {
    private struct SetAside {
        let element: AuditElement
        let part: Int
        let finding: String
        let placement: Placement
    }

    let section: Int
    let visibleHeight: CGFloat
    private var seen: [AuditElement] = []
    private var setAsideElements: [SetAside] = []

    init(section: Int, visibleHeight: CGFloat) {
        self.section = section
        self.visibleHeight = visibleHeight
    }

    /// How many findings were set aside (the same element in several parts counts each time).
    var setAsideCount: Int { setAsideElements.count }

    /// The section's elements that lie wholly inside the visible area in `part`. Those are judged by the audit
    /// in that part.
    mutating func recordWhollyOnScreen(_ elements: [AuditElement], part: Int) {
        seen += elements
    }

    mutating func setAside(
        _ element: AuditElement, part: Int, finding: String, placement: Placement = .whollyAbove
    ) {
        setAsideElements.append(SetAside(element: element, part: part, finding: finding, placement: placement))
    }

    func failures(page: String) -> [String] {
        var reported: [AuditElement] = []
        var messages: [String] = []
        for aside in setAsideElements where !reported.contains(aside.element) {
            reported.append(aside.element)
            let how = aside.placement == .straddling ? "the element crosses an edge of the visible area"
                : "the element is wholly off screen"
            let who = "\(page) section \(section): \(aside.element.summary), finding '\(aside.finding)' "
                + "set aside because \(how) in part \(aside.part)"
            if aside.element.relativeFrame.height > visibleHeight + 2 * CatalogAuditGeometry.areaTolerance {
                messages.append("\(who), and the element is taller than the visible area (\(Int(visibleHeight)) pt), "
                    + "so it can never be audited wholly on screen")
            } else if !seen.contains(aside.element) {
                messages.append("\(who), and it is never wholly on screen in another part, so it was never judged")
            }
        }
        return messages
    }
}
