/// The tour's own controls, from the catalog's `tour.*` keys (docs/09 §7.12). The stops' text is in the pack.
struct TourContent: Equatable {
    let skip: String
    let start: String
    let next: String
    let back: String
    let finish: String
    private let title: String
    private let positionTemplate: String

    init(copy: AppCopy) {
        title = copy("tour.title")
        positionTemplate = copy("tour.position")
        skip = copy("tour.skip")
        start = copy("tour.start")
        next = copy("tour.next")
        back = copy("tour.back")
        finish = copy("tour.finish")
    }

    /// "Quick tour · 3 of 8": the frame joins the two keys with a middle dot (TourBody.dc.html line 23).
    func header(position: Int, count: Int) -> String {
        let place = positionTemplate.replacingOccurrences(of: "{n}", with: String(position))
            .replacingOccurrences(of: "{count}", with: String(count))
        return "\(title) · \(place)"
    }

    /// Start the tour on the first stop, Go to Today on the last, Next in between (line 339).
    func nextTitle(position: Int, count: Int) -> String {
        if position == count { return finish }
        return position == 1 ? start : next
    }
}
