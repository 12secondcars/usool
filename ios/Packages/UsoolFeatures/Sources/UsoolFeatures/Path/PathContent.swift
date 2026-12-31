import UsoolDomain

/// Every word the Path shows around the content pack's stage and lesson text, from the catalog's `path.*` keys
/// (docs/09 §7.11).
struct PathContent: Equatable {
    struct Filter: Equatable, Identifiable {
        let id: PathLayout.Filter
        let label: String
    }

    let title: String
    let intro: String
    let filterAll: String
    let filterEssentials: String
    let essential: String
    private let progressTemplate: String

    init(copy: AppCopy) {
        title = copy("path.title")
        intro = copy("path.intro")
        filterAll = copy("path.filter.all")
        filterEssentials = copy("path.filter.essentials")
        essential = copy("path.essential")
        progressTemplate = copy("path.progress")
    }

    var filters: [Filter] {
        PathLayout.Filter.allCases.map { filter in
            switch filter {
            case .all: Filter(id: filter, label: filterAll)
            case .essentials: Filter(id: filter, label: filterEssentials)
            }
        }
    }

    func progress(done: Int, total: Int) -> String {
        progressTemplate.replacingOccurrences(of: "{done}", with: String(done))
            .replacingOccurrences(of: "{total}", with: String(total))
    }
}
