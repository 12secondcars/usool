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

    @Test func widestRowsAtAX5OnBothPhones() {
        // Zuhr has the widest time (12:06 PM) and Maghrib the longest name.
        let view = VStack(spacing: UsoolSpace.scale[4]) { card(1); card(3) }.padding(20)
        assertSnapshot(of: view, name: "prayertimecard_ax5_widest", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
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

    @Test("G2-09 the card shows the time, the window text and the units line it is given")
    func cardShows() {
        let shown = ViewReflection.texts(in: card(2)).map(\.string)
        #expect(shown.contains("2:24 PM"))
        #expect(shown.contains(Samples.prayerWindows[2]))
        #expect(shown.contains("4 units · all silent"))
        let fajr = ViewReflection.texts(in: card(0)).map(\.string)
        #expect(fajr.contains("6:04 AM"))
        #expect(fajr.contains("2 units · first two aloud"))
    }

    @Test("A11Y-3 the card says one sentence for the name and units; the blocks are hidden, the next card says so")
    func cardSays() {
        let next = ViewReflection.attachments(in: card(2, isNext: true)).filter { !$0.labels.isEmpty }
        #expect(next.count == 2)
        #expect(next[0].labels == ["Next prayer: ʿAsr, Afternoon. 4 units, all silent"])
        #expect(!next[0].hiddenByAncestor)
        #expect(next[1].labels == ["4 units, all silent"], "the blocks' own label")
        #expect(next[1].hiddenByAncestor, "is not a second stop")
        let zuhr = ViewReflection.attachments(in: card(1)).flatMap(\.labels)
        #expect(zuhr.first == "Zuhr, Midday. 4 units, all silent")
    }

    @Test("G2-09 the title is set like UsoolText: the style's tracking, never below the no-ligature floor")
    func titleTracking() {
        let name = TwoStyleTitle.Run(text: "ʿAsr", style: .headline, weight: nil, color: UsoolColor.Text.primary)
        let english = TwoStyleTitle.Run(
            text: " · Afternoon", style: .caption, weight: .semibold, color: UsoolColor.Text.muted
        )
        let attributed = TwoStyleTitle.attributed(
            first: name, second: english, firstTracking: UsoolFont.tracking(.headline),
            secondTracking: UsoolFont.tracking(.caption)
        )
        let runs = Array(attributed.runs)
        #expect(runs.count == 2)
        #expect(runs[0].tracking == max(UsoolFont.tracking(.headline), UsoolFont.ligatureFreeTracking))
        #expect(runs[1].tracking == max(UsoolFont.tracking(.caption), UsoolFont.ligatureFreeTracking))
        #expect(runs.allSatisfy { ($0.tracking ?? 0) >= UsoolFont.ligatureFreeTracking })
    }

    @Test("G2-09 the card uses the prototype's compact metrics: 12 and 16 padding, 8 between rows")
    func usesCompactCard() {
        var compact: [Bool] = []
        ViewReflection.walk(card(1), hidden: false, intoBodies: false) { node, _ in
            guard String(describing: type(of: node)).hasPrefix("Card<") else { return }
            compact += Mirror(reflecting: node).children.compactMap { $0.label == "compact" ? $0.value as? Bool : nil }
        }
        #expect(compact == [true])
        #expect(CardMetrics.rowSpacing(compact: true) == UsoolSpace.scale[4])
    }

    @Test("A11Y-3 the unit line and the blocks agree for Maghrib (3 units, first two aloud)")
    func unitLine() {
        let locale = Locale(identifier: "en_CA")
        #expect(UnitBlocks.line(units: 3, firstTwoAloud: true, locale: locale) == "3 units · first two aloud")
        #expect(UnitBlocks(units: 3, firstTwoAloud: true).isAloud == [true, true, false])
    }
}
