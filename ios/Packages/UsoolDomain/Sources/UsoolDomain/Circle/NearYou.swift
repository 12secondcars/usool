import Foundation

/// Circle's Near you (PRD §6.16): which partners to list, decided on the device. `/directory` takes no location,
/// so the phone picks the partners within `radiusKm` of the user's place, nearest first.
public enum NearYou {
    /// PRD §6.16: partner orgs within 50 km.
    public static let radiusKm = 50.0

    /// The items within `radiusKm` of `origin`, nearest first; ties keep their order. An item whose coordinate is
    /// nil is left out.
    public static func within<Item>(
        _ items: [Item], of origin: Qiblah.Coordinate, at coordinate: (Item) -> Qiblah.Coordinate?
    ) -> [Item] {
        items.enumerated()
            .compactMap { index, item -> Measured<Item>? in
                guard let place = coordinate(item) else { return nil }
                let distance = Qiblah.distanceKm(from: origin, to: place)
                return distance <= radiusKm ? Measured(index: index, distance: distance, item: item) : nil
            }
            .sorted { ($0.distance, $0.index) < ($1.distance, $1.index) }
            .map(\.item)
    }

    private struct Measured<Item> {
        let index: Int
        let distance: Double
        let item: Item
    }

    /// True when a partner verified on `day` ("yyyy-MM-dd") was verified in the last 12 months: on or after the same
    /// day a year before `today`, as `/directory` decides (PRD §6.16 AC). A cached directory can be older than the
    /// server's answer, so the phone checks again. A day that does not parse is not current.
    public static func isCurrent(verifiedOn day: String, today: Date, calendar: Calendar) -> Bool {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let verified = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])),
              let cutoff = calendar.date(byAdding: .year, value: -1, to: calendar.startOfDay(for: today))
        else { return false }
        return verified >= cutoff
    }
}
