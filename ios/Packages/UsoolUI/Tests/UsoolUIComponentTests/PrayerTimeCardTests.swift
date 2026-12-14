import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("PrayerTimeCard")
struct PrayerTimeCardTests {
    private typealias Samples = PreviewSamples

    private func card(_ index: Int, isNext: Bool = false) -> PrayerTimeCard {
        PrayerTimeCard(
            name: Samples.prayerNames[index], englishName: Samples.prayerEnglish[index],
            arabicName: Samples.prayerArabic[index], time: Samples.prayerTimes[index],
            window: Samples.prayerWindows[index], units: Samples.prayerUnits[index],
            firstTwoAloud: Samples.prayerAloud[index], isNext: isNext
        )
    }

    private var list: some View {
        VStack(spacing: UsoolSpace.scale[4]) {
            ForEach(0..<5, id: \.self) { card($0, isNext: $0 == 2) }
        }
        .padding(20)
    }

    @Test func fivePrayersWithTheNextOutlinedAtDefaultAndAX3() {
        assertSnapshot(of: list, name: "prayertimecard_list", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(
            of: card(2, isNext: true).padding(20), name: "prayertimecard_ax5", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-09 the next prayer is the gold outlined card, the others are standard")
    func variants() {
        #expect(card(2, isNext: true).variant == .outlinedGold)
        #expect(card(2).variant == .standard)
    }

    @Test("A11Y-3 the next card says so in its label, the others do not")
    func nextIsSaidInWords() {
        let next = PrayerTimeCard.headerLabel(name: "ʿAsr", englishName: "Afternoon", isNext: true)
        #expect(next == "Next prayer: ʿAsr, Afternoon")
        #expect(PrayerTimeCard.headerLabel(name: "Fajr", englishName: "Dawn", isNext: false) == "Fajr, Dawn")
    }

    @Test("G2-09 the card shows what it is given and computes nothing")
    func valuesPassThrough() {
        let asr = card(2)
        #expect(asr.name == "ʿAsr")
        #expect(asr.time == "2:24 PM")
        #expect(asr.units == 4)
        #expect(asr.window == Samples.prayerWindows[2])
    }

    @Test("A11Y-3 the unit line and the blocks agree for Maghrib (3 units, first two aloud)")
    func unitLine() {
        let locale = Locale(identifier: "en_CA")
        #expect(UnitBlocks.line(units: 3, firstTwoAloud: true, locale: locale) == "3 units · first two aloud")
        #expect(UnitBlocks(units: 3, firstTwoAloud: true).isAloud == [true, true, false])
    }
}
