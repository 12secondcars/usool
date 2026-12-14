#if DEBUG
import Foundation

/// Qiblah samples for previews, the catalog and snapshot tests. Numbers and copy come from the Toronto fixture
/// (`content/fixtures/toronto-2026-11-29.yaml`, `prayerTimes.frameText`: "54.6°", "from north, NE",
/// "The Kaʿbah is 10,496 km away") and from the prototype's Qibla frame (the default place and its note, the status
/// line when the compass is off). The turn amounts and headings are illustrative inputs, not facts about any place.
extension PreviewSamples {
    /// fixture `prayerTimes.frameText` ("54.6°")
    static let qiblahBearing = 54.6
    /// fixture `prayerTimes.frameText` ("10,496 km")
    static let qiblahDistanceKm = 10_496.0
    /// prototype/Qibla.dc.html default state (`place`, `placeSub`)
    static let qiblahPlace = "Toronto"
    static let qiblahPlaceNote: LocalizedStringResource = "approximate"
    /// prototype/Qibla.dc.html `statusText` when the compass is off
    static let qiblahStatusOff: LocalizedStringResource = "Turn on the compass to start"
    /// docs/04 §6.11 and `Qiblah.Instruction.catalogKey`
    static let qiblahStatusAligned: LocalizedStringResource = "You're facing the qiblah"
    static let qiblahStatusRight12: LocalizedStringResource = "Turn right 12°"
    static let qiblahStatusRight55: LocalizedStringResource = "Turn right 55°"
    static let qiblahStatusLeft145: LocalizedStringResource = "Turn left 145°"
    /// A real city name that is in `content/` (lessons 3.11 and 5.3), for a place name longer than "Toronto".
    static let qiblahPlaceJerusalem = "Jerusalem"
    /// A three-digit bearing, an illustrative input (not a fact about any place) for the stats cell's width.
    static let qiblahBearingThreeDigits = 295.4
    /// A long place name, to check the stats cell wraps instead of clipping.
    static let qiblahLongPlace = "Mississauga, Ontario"
}
#endif
