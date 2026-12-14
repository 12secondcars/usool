#if DEBUG
import Foundation

/// Qiblah samples for previews, the catalog and snapshot tests. Numbers and copy come from the Toronto fixture
/// (`content/fixtures/toronto-2026-11-29.yaml`, `prayerTimes.frameText`: "54.6°", "from north, NE",
/// "The Kaʿbah is 10,496 km away") and from the prototype's Qibla frame (the default place and its note, the status
/// line when the compass is off). The turn amounts and headings are illustrative inputs, not facts about any place.
/// No sample pairs a real place with numbers that are not its own.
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
    /// docs/13 §4.3 case QB-10: Jakarta (-6.2088, 106.8456) has a qiblah bearing of 295.2 degrees and is 7,920 km from
    /// the Kaʿbah. A real place with its own numbers, and a three-digit bearing for the stats cell and the mini card.
    static let qiblahPlaceJakarta = "Jakarta"
    static let qiblahBearingJakarta = 295.2
    static let qiblahDistanceKmJakarta = 7_920.0
    /// A made-up word, not a place, long enough that a stats cell cannot hold it and the strip stacks.
    static let qiblahLongWord = "Longwordplaceholder"
}
#endif
