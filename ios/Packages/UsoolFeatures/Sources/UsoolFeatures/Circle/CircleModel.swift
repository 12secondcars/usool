import Foundation
import Observation
import UsoolDomain
import UsoolUI

/// Circle's Near you (PRD §6.16): nothing until it loads, then a city prompt, the verified partners within 50 km as
/// rows, or the no-partners state. The user's place stays on the phone: the directory is fetched whole.
@MainActor
@Observable
final class CircleModel {
    /// One Near you row: a partner's Friday prayer or its new-Muslim circle, with the time already written out.
    struct Row: Equatable, Identifiable {
        let id: String
        let kind: NearYouList.RowKind
        let name: String
        let time: String
    }

    enum NearYou: Equatable {
        case loading
        /// No city and no position saved: choose a city first (09 §7.7 `empty.circleNoLocation`).
        case noLocation
        case rows([Row])
        /// Nothing verified within 50 km, or no answer and nothing cached (09 §7.7 `empty.circleNoPartners`).
        case noPartners
    }

    /// The partner a partner link set, with its https contact link: "Ask {partner} for a mentor" (PRD §6.16).
    struct Mentor: Equatable {
        let name: String
        let contact: URL
    }

    private(set) var nearYou: NearYou = .loading
    private(set) var mentor: Mentor?
    private let origin: Qiblah.Coordinate?
    private let partnerSlug: String?
    private let loader: any DirectoryLoading
    private let now: () -> Date
    private let calendar: Calendar

    init(
        origin: Qiblah.Coordinate?, partnerSlug: String?, loader: any DirectoryLoading, now: @escaping () -> Date,
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.origin = origin
        self.partnerSlug = partnerSlug
        self.loader = loader
        self.now = now
        self.calendar = calendar
    }

    func load() async {
        guard origin != nil || partnerSlug != nil else {
            nearYou = .noLocation
            return
        }
        let partners = (try? await loader.partners()) ?? []
        let today = now()
        let current = partners.filter {
            UsoolDomain.NearYou.isCurrent(verifiedOn: $0.verifiedOn, today: today, calendar: calendar)
        }
        mentor = current.first { $0.slug == partnerSlug }.flatMap { partner in
            partner.contactURL.flatMap { $0.scheme == "https" ? Mentor(name: partner.name, contact: $0) : nil }
        }
        guard let origin else {
            nearYou = .noLocation
            return
        }
        let rows = UsoolDomain.NearYou.within(current, of: origin) { $0.coordinate }.flatMap(rows(for:))
        nearYou = rows.isEmpty ? .noPartners : .rows(rows)
    }

    private func rows(for partner: DirectoryPartner) -> [Row] {
        var rows: [Row] = []
        if let time = partner.jumuahTime.flatMap(clock) {
            rows.append(Row(id: "\(partner.slug).jumuah", kind: .fridayPrayer, name: partner.name, time: time))
        }
        if let day = partner.circleDay, !day.isEmpty, let time = partner.circleTime.flatMap(clock) {
            rows.append(
                Row(id: "\(partner.slug).circle", kind: .newMuslimCircle, name: partner.name, time: "\(day) \(time)")
            )
        }
        return rows
    }

    /// "13:30" as the phone writes a time ("1:30 PM" in English); nil when it is not an hour and minute.
    private func clock(_ text: String) -> String? {
        let parts = text.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]),
              let date = calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: now())
        else { return nil }
        var style = Date.FormatStyle(date: .omitted, time: .shortened, calendar: calendar, timeZone: calendar.timeZone)
        style.locale = calendar.locale ?? .autoupdatingCurrent
        return date.formatted(style)
    }
}
