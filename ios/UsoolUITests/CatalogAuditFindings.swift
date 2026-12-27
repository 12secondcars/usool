import XCTest

/// Audit findings where the layout is correct and the audit's Dynamic Type heuristic disagrees. Approved by
/// Josh: seven on 2 Dec 2026 (docs/HUMAN-PENDING.md H-28) and the takbir on the PhraseBlock and PrayerStep
/// pages on 10 Dec 2026 (H-34). Each entry is exact (page, issue type, element label), names the sections
/// of its page where the finding occurs, and has its reason. Nothing else may be ignored: the same finding
/// in another section fails, and so does a listed section where it stops occurring. The list only grows
/// when Josh approves an entry.
struct KnownFalsePositive: Hashable {
    let page: String
    let type: XCUIAccessibilityAuditType.RawValue
    let label: String

    init(page: String, type: XCUIAccessibilityAuditType, label: String) {
        self.page = page
        self.type = type.rawValue
        self.label = label
    }
}

struct Approval {
    /// Sections of the page, counted from 1 as the Next section button counts them.
    let sections: Set<Int>
    let reason: String

    init(sections: Set<Int>, _ reason: String) {
        self.sections = sections
        self.reason = reason
    }
}

/// One approved finding in one section.
struct Occurrence: Hashable {
    let finding: KnownFalsePositive
    let section: Int
}

enum CatalogAuditApprovals {
    /// The UsoolTabBar page shows six tab bars, one per section, and each draws all five labels.
    static let tabBarSections: Set<Int> = [1, 2, 3, 4, 5, 6]

    static let tabLabelReason =
        "03 §8: tab labels cap at AX1 and show the Large Content Viewer on long press (Apple's tab bar guidance)"

    /// The takbir as the audit reports it: the label of `PreviewSamples.takbir` in UsoolUI.
    static let takbir = "ٱللَّهُ أَكْبَرُ"

    static let knownFalsePositives: [KnownFalsePositive: Approval] = [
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
}

/// Where the Next section button says the page is: section s of S, and part p of P when the section is shown
/// in parts. Read from its value, "Section 4 of 13" or "Section 4 of 13, part 2 of 3".
struct Position: Equatable {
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

/// What the audit harness asks of the screen. Pure, so `CatalogAuditHarnessTests` can check it without a device.
enum CatalogAuditGeometry {
    /// How far to drag the catalog list, in points (positive drags the content up), to bring a row to the middle of
    /// the visible area. Zero when the row already lies wholly inside the area, with `margin` to spare. A row that
    /// only touches the edge is not reachable: XCUITest calls a row at y 873.7 on an 874 pt screen hittable, but a
    /// tap lands at the row's centre, below the screen, and does nothing.
    static func dragToReach(row: CGRect, visible: CGRect, margin: CGFloat = 24) -> CGFloat {
        let safe = visible.insetBy(dx: 0, dy: margin)
        if row.minY >= safe.minY && row.maxY <= safe.maxY { return 0 }
        return row.midY - visible.midY
    }

    /// Whether the section on screen must lie wholly inside the visible area. The page shows a section in parts when
    /// the section plus the breathing room above it is taller than the area, and says so in the Next section
    /// button's value; a section in parts is judged by how much of the area it fills instead. The frame alone cannot
    /// tell: at AX5 the AnswerOption section is 752 pt tall, less than the 758 pt area, but with the room above it
    /// the page shows it in two parts.
    static func mustBeWhollyInside(_ position: Position) -> Bool { position.parts == 1 }

    /// Whether a section shown in parts is on screen as its position says. A part that is not the last must fill the
    /// visible area with the section (at least 90 %). The last part may end below the section's last element, with
    /// blank room under it (the page adds room so a part can start in a gap), so it must instead show the section's
    /// whole end, its frame ending inside the area, and some of the section.
    static func partIsShown(frame: CGRect, visible: CGRect, position: Position) -> Bool {
        let shown = frame.intersection(visible)
        if position.part < position.parts { return shown.height >= visible.height * 0.9 }
        return shown.height > 0 && frame.maxY <= visible.maxY + 1
    }
}
