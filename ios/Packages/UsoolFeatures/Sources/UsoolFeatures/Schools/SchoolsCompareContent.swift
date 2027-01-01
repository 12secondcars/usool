import Foundation
import UsoolUI

/// Schools compared's own words, from the catalog's `schools.*` keys (docs/09 §7.19, verbatim from the frames) and the
/// school names in `welcome.school.*`. Titles, intros, issues, the footer and the link are the pack's.
struct SchoolsCompareContent {
    let back: String
    let kicker: String
    let filterLabel: String
    let labels: SchoolFilter.Labels
    private let copy: AppCopy

    init(copy: AppCopy) {
        self.copy = copy
        back = copy("schools.back")
        kicker = copy("schools.kicker")
        filterLabel = copy("schools.filter.label")
        labels = SchoolFilter.Labels(
            all: copy("schools.filter.all"), hanafi: copy("welcome.school.hanafi"),
            maliki: copy("welcome.school.maliki"), shafii: copy("welcome.school.shafii"),
            hanbali: copy("welcome.school.hanbali")
        )
    }

    /// "12 differences on this page." for all four; for one school, "Showing the Hanafi ruling for each of the 12
    /// differences."
    func summary(filter: SchoolFilterChoice, count: Int) -> String {
        let name: String
        switch filter {
        case .all: return copy("schools.summary.all", ["count": "\(count)"])
        case .hanafi: name = labels.hanafi
        case .maliki: name = labels.maliki
        case .shafii: name = labels.shafii
        case .hanbali: name = labels.hanbali
        }
        return copy("schools.summary.school", ["school": name, "count": "\(count)"])
    }
}
