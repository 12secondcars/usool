import Foundation
import UsoolDomain
import UsoolUI

/// Every word the Qiblah screen shows outside the dial and the stats (which carry their own), from the catalog's
/// `qiblah.*` keys (docs/09 §7.17, verbatim from prototype/Qibla.dc.html) and the compass lines in §7.7.
struct QiblahContent {
    let back: String
    let kicker: String
    let title: String
    let heading: String
    let instruction: String
    let start: String
    let tipsTitle: String
    let tips: [String]
    let tipsNote: String
    let openSettings: String
    let noLocation: NextPrayerCard.NoLocation
    private let copy: AppCopy
    private let locale: Locale

    init(copy: AppCopy, locale: Locale = .current) {
        self.copy = copy
        self.locale = locale
        back = copy("qiblah.back")
        kicker = copy("qiblah.kicker")
        title = copy("qiblah.title")
        heading = copy("qiblah.heading")
        instruction = copy("qiblah.instruction")
        start = copy("qiblah.start")
        tipsTitle = copy("qiblah.tips.title")
        tips = ["flat", "calibrate", "point", "check"].map { copy("qiblah.tips.\($0)") }
        tipsNote = copy("qiblah.tips.direction")
        openSettings = copy("error.compassMagnetic.action")
        noLocation = TodayContent(copy: copy, locale: locale).noLocation
    }

    /// The words under the dial: the prompt while off, else which way to turn.
    func status(_ instruction: Qiblah.Instruction?, status: QiblahDial.Status) -> String {
        guard status != .off, let instruction else { return copy("qiblah.status.off") }
        switch instruction {
        case .facingQiblah: return copy("qiblah.status.facing")
        case let .turnRight(degrees): return copy("qiblah.status.turnRight", ["degrees": number(degrees)])
        case let .turnLeft(degrees): return copy("qiblah.status.turnLeft", ["degrees": number(degrees)])
        case .atKaabah: return copy("qiblah.status.atKaabah")
        }
    }

    func note(_ note: QiblahModel.Note, place: QiblahPlace) -> String {
        switch note {
        case .waiting: copy("qiblah.waiting")
        case .finding: copy("qiblah.finding")
        case .noReading: copy("error.compassNone.body")
        case .noCompass: copy("error.compassUnavailable.body")
        case .magnetic: copy("error.compassMagnetic.body")
        case .locationNotShared: copy("qiblah.locationNotShared", ["place": placeName(place)])
        }
    }

    /// The city's name, or the phone's rounded position ("45.42, -75.7"), as the frame shows it.
    func placeName(_ place: QiblahPlace) -> String {
        if let name = place.name { return name }
        let style = FloatingPointFormatStyle<Double>(locale: locale).precision(.fractionLength(0...2))
            .grouping(.never)
        return "\(place.coordinate.latitude.formatted(style)), \(place.coordinate.longitude.formatted(style))"
    }

    func placeNote(_ place: QiblahPlace) -> String {
        copy(place.isPhone ? "qiblah.place.yourLocation" : "qiblah.place.approximate")
    }

    func locate(located: Bool) -> String { copy(located ? "qiblah.located" : "qiblah.locate") }

    private func number(_ value: Int) -> String { value.formatted(.number.locale(locale)) }
}
