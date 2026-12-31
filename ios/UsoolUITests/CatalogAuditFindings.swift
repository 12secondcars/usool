import XCTest

/// Audit findings where the layout is correct and the audit's Dynamic Type heuristic disagrees. Approved by
/// Josh: seven on 2 Dec 2026 (docs/HUMAN-PENDING.md H-28), the takbir on the PhraseBlock and PrayerStep
/// pages on 10 Dec 2026 (H-34), and the findings of H-42 on 27 Dec 2026, including the same element wherever the
/// catalog shows it (H-42 f) and the NameCard Arabic (H-42 g). Each entry is exact (page, issue type,
/// element label), names the sections of its page where the finding occurs, and has its reason. Nothing else may be
/// ignored: the same finding in another section fails, and so does a listed section where it stops occurring.
/// The list only grows when Josh approves an entry.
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

/// An approved finding that is exact to one part of one section at one text size, and that the audit reports with no
/// element. Nothing is a wildcard: page, size, section, part and message must all match, and the finding must name no
/// element.
struct ExactException: Hashable {
    let page: String
    /// The text size's raw value in the harness, for example "accessibility5".
    let size: String
    let section: Int
    let part: Int
    let message: String
}

/// An element the audit has been seen to attribute an approved finding to. Identified by its identifier when it has
/// one, and otherwise by its type and label.
struct RecordedElement: Hashable {
    let type: XCUIElement.ElementType
    let identifier: String
    let label: String

    init(_ type: XCUIElement.ElementType, identifier: String = "", label: String) {
        self.type = type
        self.identifier = identifier
        self.label = label
    }

    /// Whether the audit's element is this one.
    func matches(_ other: RecordedElement) -> Bool {
        if !identifier.isEmpty { return identifier == other.identifier }
        return type == other.type && label == other.label
    }
}

enum CatalogAuditApprovals {
    static let elementlessContrastMessage = "Contrast failed for SwiftUI.AccessibilityNode"
    static let elementlessTextClippedMessage = "Text of this element may be clipped at larger Dynamic Type sizes."

    static let sectionContrastReason =
        "H-42 (j): the audit names no element; AuditSectionContrastTests measured every text and mark in the section "
            + "at AX5 and all are at least 4.5:1 (the lowest is 4.88)"

    static let tourOverlayContrastReason =
        "H-42 (l): the audit names no element; AuditSectionContrastTests tourOverlaySectionFourTextsAndMarksAtAX5 "
            + "(4f26434) measured all 20 texts and every mark in the section at AX5, the lowest 5.23:1"

    /// Each is checked in the run of its own size, where it is reported; the run fails if one is no longer reported.
    static let exactExceptions: [ExactException: String] = [
        ExactException(
            page: "DataTable", size: "accessibility5", section: 1, part: 2, message: elementlessContrastMessage
        ): sectionContrastReason,
        ExactException(
            page: "StageAccordion", size: "accessibility5", section: 1, part: 2, message: elementlessContrastMessage
        ): sectionContrastReason,
        ExactException(
            page: "StageAccordion", size: "accessibility5", section: 2, part: 2, message: elementlessContrastMessage
        ): sectionContrastReason,
        ExactException(
            page: "TourOverlay", size: "accessibility5", section: 4, part: 2, message: elementlessContrastMessage
        ): tourOverlayContrastReason,
        ExactException(
            page: "TourOverlay", size: "accessibility5", section: 4, part: 3, message: elementlessContrastMessage
        ): tourOverlayContrastReason,
        // H-42 (g): the audit reports the NameCard Arabic clip with no element. Exact to the one site and message
        // where real runs report it (27 Dec 2026): the standard size, section 1, part 1. Nothing else on NameCard.
        ExactException(
            page: "NameCard", size: "standard", section: 1, part: 1, message: elementlessTextClippedMessage
        ): nameCardReason,
    ]

    /// The elements the audit attributed the approved finding to in real runs on this Mac (27 Dec 2026 and after,
    /// build/approval-sites.txt), each wholly above or straddling the visible area and so set aside (H-42 e and h).
    /// A set-aside finding counts the exception as seen only on one of these. A site with none listed counts only
    /// the elementless finding.
    static let exceptionElements: [ExactException: Set<RecordedElement>] = [
        ExactException(
            page: "DataTable", size: "accessibility5", section: 1, part: 2, message: elementlessContrastMessage
        ): [RecordedElement(.staticText, label: "Cell text")],
        ExactException(
            page: "StageAccordion", size: "accessibility5", section: 1, part: 2, message: elementlessContrastMessage
        ): [RecordedElement(.staticText, label: "4 of 4 done")],
        ExactException(
            page: "StageAccordion", size: "accessibility5", section: 2, part: 2, message: elementlessContrastMessage
        ): [RecordedElement(.staticText, label: "2 of 13 done")],
        ExactException(
            page: "TourOverlay", size: "accessibility5", section: 4, part: 3, message: elementlessContrastMessage
        ): [RecordedElement(.staticText, label: "Short surahs for your prayer")],
    ]

    /// The most findings each exact exception's site may report in one audit of that part: an upper bound, not an
    /// expected count, because some sites report intermittently (StageAccordion section 2 part 2 in about half the
    /// runs) and XCUITest attributes the same finding to an element on some runs and to none on others. Elementless
    /// findings and set-aside findings on a recorded element both count. A run that reports more fails. This caps
    /// what was approved; it does not widen it. TourOverlay: twice in each of parts 2 and 3 (H-42 l). The other sites:
    /// the most the recorded runs showed at the site, which is one (the run log keeps one line per distinct finding, so
    /// a repeat would show up in the attached counts, see `exactFindingCounts`).
    static let maxFindings: [ExactException: Int] = [
        ExactException(
            page: "DataTable", size: "accessibility5", section: 1, part: 2, message: elementlessContrastMessage
        ): 1,
        ExactException(
            page: "StageAccordion", size: "accessibility5", section: 1, part: 2, message: elementlessContrastMessage
        ): 1,
        ExactException(
            page: "StageAccordion", size: "accessibility5", section: 2, part: 2, message: elementlessContrastMessage
        ): 1,
        ExactException(
            page: "TourOverlay", size: "accessibility5", section: 4, part: 2, message: elementlessContrastMessage
        ): 2,
        ExactException(
            page: "TourOverlay", size: "accessibility5", section: 4, part: 3, message: elementlessContrastMessage
        ): 2,
        ExactException(
            page: "NameCard", size: "standard", section: 1, part: 1, message: elementlessTextClippedMessage
        ): 1,
    ]

    /// The failure for a site that reported more findings than its cap, or nil when the count is within it.
    static func capExceededMessage(site: ExactException, count: Int) -> String? {
        let cap = maxFindings[site] ?? 0
        guard count > cap else { return nil }
        return "\(site.page) [\(site.size)] section \(site.section) part \(site.part): \(count) findings of "
            + "'\(site.message)', but at most \(cap) are approved at this site"
    }

    /// The key an elementless finding is looked up by. The message is the issue's `detailedDescription`, the only
    /// text that names the failing type ("Contrast failed for SwiftUI.AccessibilityNode"); `compactDescription` is
    /// just "Contrast failed" and would never match.
    static func exactException(for target: AuditTarget, message: String) -> ExactException {
        ExactException(
            page: target.page, size: target.size, section: target.section, part: target.part, message: message
        )
    }

    /// The listed exception a contrast finding at this site counts as seen, if any. XCUITest attributes the same
    /// finding to an element on some runs and to none on others, so the site's exception is seen when the finding
    /// is the elementless message (`element` nil) or sits on one of the elements recorded for that site. A finding
    /// on any other element at the same site, or of any other audit type, counts nothing.
    static func exceptionSeen(
        at target: AuditTarget, auditType: XCUIAccessibilityAuditType, element: RecordedElement?
    ) -> ExactException? {
        guard auditType == .contrast else { return nil }
        let key = exactException(for: target, message: elementlessContrastMessage)
        guard exactExceptions[key] != nil else { return nil }
        guard let element else { return key }
        let recorded = exceptionElements[key] ?? []
        return recorded.contains { $0.matches(element) } ? key : nil
    }

    /// The approved exact exception a finding at this site is, if any: every field of the site and the message must
    /// match, and the finding must name no element.
    static func approvedExactException(for target: AuditTarget, message: String, hasElement: Bool) -> ExactException? {
        let exact = exactException(for: target, message: message)
        return !hasElement && exactExceptions[exact] != nil ? exact : nil
    }

    /// The listed exceptions whose site produced no contrast finding in the run.
    static func staleExactExceptions(seen: Set<ExactException>) -> [ExactException] {
        Array(Set(exactExceptions.keys).subtracting(seen))
    }

    /// The UsoolTabBar page shows six tab bars, one per section, and each draws all five labels.
    static let tabBarSections: Set<Int> = [1, 2, 3, 4, 5, 6]

    static let tabLabelReason =
        "03 §8: tab labels cap at AX1 and show the Large Content Viewer on long press (Apple's tab bar guidance)"

    /// The takbir as the audit reports it: the label of `PreviewSamples.takbir` in UsoolUI.
    static let takbir = "ٱللَّهُ أَكْبَرُ"

    static let nextLessonCapReason =
        "H-42 (a): the lesson Next button caps its text at AX4 (ADR 025 C, H-39 w)"
    static let tourTabsReason =
        "H-42 (a): the tour's tab labels cap at AX1, the tab bar's approved cap (03 §8)"
    static let qiblahLettersReason =
        "H-42 (c): the letters drawn on the dial and the mini card's N keep their cap; "
            + "readouts scale fully (G2-75)"
    static let openingReason =
        "H-42 (a): the Arabic phrase on the Opening, the same Amiri overhang as the takbir (H-34)"
    static let disabledMiniReason =
        "H-42 (a): the disabled Qiblah mini card; WCAG exempts inactive controls"
    static let skeletonReason =
        "H-42 (a): low contrast and clipping on the Skeleton placeholder, which is hidden from VoiceOver"
    static let titlesReason =
        "H-42 (b): the title keeps the prototype's line height; the snapshots show every glyph "
            + "drawn in full at AX5"
    static let nameCardReason =
        "H-42 (g): the NameCard Arabic row, the Amiri overhang of H-34; NameCardArabicInkTests (0da1fb6) shows every "
            + "glyph inside the row at default, AX3 and AX5. The audit reports no element; approved only at the "
            + "standard size, section 1, part 1, with this exact message"
    static let permissionReason =
        "H-42 (d): 'Choose a city instead' is whole at every size; PermissionPromptWrapTests checks"
            + " the text frame and the last glyph's ink"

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

        // nextLessonCap
        KnownFalsePositive(page: "NextLessonButton", type: .dynamicType, label: "Check your understanding"):
            Approval(sections: [2], nextLessonCapReason),
        KnownFalsePositive(page: "NextLessonButton", type: .dynamicType, label: "Next: Ghusl, the ritual bath"):
            Approval(sections: [1], nextLessonCapReason),
        KnownFalsePositive(page: "NextLessonButton", type: .dynamicType, label: "Stage complete: back to the path"):
            Approval(sections: [3], nextLessonCapReason),

        // tourTabs
        KnownFalsePositive(page: "TourOverlay", type: .dynamicType, label: "Heart"):
            Approval(sections: [1, 2, 3, 4], tourTabsReason),
        KnownFalsePositive(page: "TourOverlay", type: .dynamicType, label: "Path"):
            Approval(sections: [1, 2, 3, 4], tourTabsReason),
        KnownFalsePositive(page: "TourOverlay", type: .dynamicType, label: "Prayer"):
            Approval(sections: [1, 2, 3, 4], tourTabsReason),
        KnownFalsePositive(page: "TourOverlay", type: .dynamicType, label: "Today"):
            Approval(sections: [1, 2, 3, 4], tourTabsReason),
        KnownFalsePositive(page: "TourOverlay", type: .dynamicType, label: "Words"):
            Approval(sections: [1, 2, 3, 4], tourTabsReason),

        // qiblahLetters
        KnownFalsePositive(page: "QiblahDial", type: .dynamicType, label: "E"):
            Approval(sections: [1, 2, 3], qiblahLettersReason),
        KnownFalsePositive(page: "QiblahDial", type: .dynamicType, label: "N"):
            Approval(sections: [1, 2, 3], qiblahLettersReason),
        KnownFalsePositive(page: "QiblahDial", type: .dynamicType, label: "S"):
            Approval(sections: [1, 2, 3], qiblahLettersReason),
        KnownFalsePositive(page: "QiblahDial", type: .dynamicType, label: "W"):
            Approval(sections: [1, 2, 3], qiblahLettersReason),
        KnownFalsePositive(page: "QiblahMiniCard", type: .dynamicType, label: "N"):
            Approval(sections: [1, 2, 3], qiblahLettersReason),

        // opening
        KnownFalsePositive(
            page: "SplashDedication", type: .textClipped,
            label: "\u{635}\u{64E}\u{62F}\u{64E}\u{642}\u{64E}\u{629}\u{64C} "
                + "\u{62C}\u{64E}\u{627}\u{631}\u{650}\u{64A}\u{64E}\u{629}\u{64C}"):
            Approval(sections: [1, 2], openingReason),

        // disabledMini
        KnownFalsePositive(page: "QiblahMiniCard", type: .contrast, label: "N"):
            Approval(sections: [3], disabledMiniReason),
        KnownFalsePositive(page: "QiblahMiniCard", type: .contrast, label: "Open the compass"):
            Approval(sections: [3], disabledMiniReason),
        KnownFalsePositive(page: "QiblahMiniCard", type: .contrast, label: "QIBLAH"):
            Approval(sections: [3], disabledMiniReason),
        KnownFalsePositive(page: "QiblahMiniCard", type: .contrast, label: "The Ka\u{2BF}bah is 10,496\u{A0}km away"):
            Approval(sections: [3], disabledMiniReason),
        KnownFalsePositive(page: "QiblahMiniCard", type: .contrast, label: "from north, NE"):
            Approval(sections: [3], disabledMiniReason),

        // skeleton
        KnownFalsePositive(page: "Skeleton", type: .textClipped, label: String(repeating: "\u{100BB7}", count: 22)):
            Approval(sections: [3], skeletonReason),
        KnownFalsePositive(page: "Skeleton", type: .textClipped, label: String(repeating: "\u{100BB7}", count: 23)):
            Approval(sections: [3], skeletonReason),
        KnownFalsePositive(page: "Skeleton", type: .textClipped, label: String(repeating: "\u{100BB7}", count: 40)):
            Approval(sections: [1, 2], skeletonReason),
        KnownFalsePositive(page: "Skeleton", type: .contrast, label: String(repeating: "\u{100BB7}", count: 22)):
            Approval(sections: [3], skeletonReason),
        KnownFalsePositive(page: "Skeleton", type: .contrast, label: String(repeating: "\u{100BB7}", count: 23)):
            Approval(sections: [3], skeletonReason),
        KnownFalsePositive(page: "Skeleton", type: .contrast, label: String(repeating: "\u{100BB7}", count: 40)):
            Approval(sections: [1, 2], skeletonReason),

        // titles
        KnownFalsePositive(page: "LessonHeader", type: .textClipped, label: "The three dimensions of Islam"):
            Approval(sections: [1], titlesReason),
        KnownFalsePositive(page: "PrayerStep", type: .textClipped, label: "Enter the prayer"):
            Approval(sections: [1], titlesReason),
        KnownFalsePositive(page: "PrayerStep", type: .textClipped, label: "Prostrate (sujud)"):
            Approval(sections: [3], titlesReason),
        KnownFalsePositive(page: "PrayerStep", type: .textClipped, label: "Sit between prostrations"):
            Approval(sections: [4], titlesReason),
        KnownFalsePositive(
            page: "QuizQuestion", type: .textClipped,
            label: "In the third or fourth unit of a prayer, what do you recite while standing?"):
            Approval(sections: [4], titlesReason),
        KnownFalsePositive(
            page: "QuizQuestion", type: .textClipped,
            label: "Which dimension is \"to worship God as though you see Him\"?"):
            Approval(sections: [1, 2, 3], titlesReason),

        // permission
        KnownFalsePositive(page: "PermissionPrompt", type: .textClipped, label: "Choose a city instead"):
            Approval(sections: [1, 3], permissionReason),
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

    /// The frames the visible area's top edge cuts: from above it to inside it. A part is planned to start in a gap
    /// (`AuditPartPlan`), so none is cut. An element is judged as a whole against the navigation bar's pixels when
    /// the edge cuts it, and fails contrast with no element named (G2-78). One taller than the area cannot start in
    /// a gap, so it is not counted. Cuts by the bottom edge are the coverage rule's business: the element is whole in
    /// the next part.
    static func elementsCutByTopEdge(_ frames: [CGRect], visible: CGRect) -> [CGRect] {
        frames.filter {
            $0.height <= visible.height && $0.minY < visible.minY - 0.01 && $0.maxY > visible.minY + cutTolerance
        }
    }

    /// The page scrolls to whole pixels (a third of a point at 3x), so an element that abuts the one above it can show
    /// one pixel of it at the top edge. The audit passes with that (StageAccordion, G2-78); two pixels is a cut.
    static let cutTolerance: CGFloat = 0.34

    /// What is wrong, if anything, when the section's frame at `when` is not the frame read before the audit, or
    /// the section is not on screen (a blank screen). The frame may differ by rounding, a point at most.
    static func stillnessProblem(before: CGRect, now: CGRect, visible: CGRect, when: String) -> String? {
        let tolerance = areaTolerance
        let same = abs(now.minY - before.minY) <= tolerance && abs(now.height - before.height) <= tolerance
        if !same { return "the page moved \(when): the section was at \(before), then at \(now)" }
        if now.intersection(visible).height <= 0 {
            return "the screen is blank \(when): the section \(now) is outside \(visible)"
        }
        return nil
    }
}
