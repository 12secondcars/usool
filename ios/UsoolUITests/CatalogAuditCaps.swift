import XCTest

/// What each exact exception approves is a number of findings at its site, not any number.
extension CatalogAuditApprovals {
    /// The most findings each exact exception's site may report in one audit of that part: an upper bound, not an
    /// expected count, because some sites report intermittently (StageAccordion section 2 part 2 in about half the
    /// runs) and XCUITest attributes the same finding to an element on some runs and to none on others. Elementless
    /// findings and set-aside findings on a recorded element both count. A run that reports more fails. This caps
    /// what was approved; it does not widen it. TourOverlay: twice in each of parts 2 and 3 (H-42 l). The other sites:
    /// the most a real run showed at the site, which is one (the run attaches the most in one audit, so
    /// a repeat shows up in the "APPROVED EXACT EXCEPTIONS SEEN" attachment).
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
}

/// Counts the findings of exact exceptions in the audits of a run, against their caps.
final class ExactFindingTally {
    private var counts: [ExactException: Int] = [:]
    private var peaks: [ExactException: Int] = [:]
    private var keptTree = false

    /// Starts a new audit (or a retry of one): the counts begin again. The peaks are kept.
    func startAudit() {
        counts = [:]
        keptTree = false
    }

    /// True once per audit: the first unapproved finding keeps the element tree, the rest do not repeat it.
    func claimElementTree() -> Bool {
        defer { keptTree = true }
        return !keptTree
    }

    /// Counts one more finding at the site. Returns the failure message when the site is over its cap.
    func count(_ site: ExactException) -> String? {
        counts[site, default: 0] += 1
        peaks[site] = max(peaks[site] ?? 0, counts[site] ?? 0)
        return CatalogAuditApprovals.capExceededMessage(site: site, count: counts[site] ?? 0)
    }

    /// The most findings one audit reported at each site over the run, with its cap, one line each.
    var peakLog: String {
        "MOST FINDINGS IN ONE AUDIT, WITH THE CAP\n" + peaks.map { site, peak in
            "\(site.page) [\(site.size)] section \(site.section) part \(site.part): \(peak) "
                + "(cap \(CatalogAuditApprovals.maxFindings[site] ?? 0))"
        }.sorted().joined(separator: "\n")
    }
}

extension XCTestCase {
    /// Adds text to the result bundle so it survives a passing run and a CI download (lifetime keepAlways).
    func attachKeepingAlways(_ text: String, _ name: String) {
        let attachment = XCTAttachment(string: text)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
