import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-71. `TwoStyleTitle` sets each run with the tracking `UsoolText` sets (`UsoolTrackingModifier`): the table's own
/// tracking where it has one (negative included), the ligature-free hairline only where it has none.
@MainActor
@Suite("TwoStyleTitle tracking")
struct TwoStyleTitleTrackingTests {
    private typealias Samples = PreviewSamples

    private func trackings(of view: some View) throws -> [CGFloat] {
        let title = try #require(ViewReflection.values(of: TwoStyleTitle.self, in: view).first)
        let runs = Mirror(reflecting: title).children.compactMap { $0.value as? TwoStyleTitle.Run }
        #expect(runs.count == 2)
        let attributed = TwoStyleTitle.attributed(
            first: runs[0], second: runs[1], firstReference: 1000, secondReference: 1000
        )
        return Array(attributed.runs).map { $0.tracking ?? .nan }
    }

    @Test("the Next prayer title: display at -0.02 em of its size, titleM at -0.01 em")
    func nextPrayerTitle() throws {
        let card = NextPrayerCard(
            kicker: "Next prayer", name: Samples.prayerNames[2], time: Samples.prayerTimes[2],
            arabicName: Samples.prayerArabic[2], description: Samples.nextPrayerDescription,
            prayers: Samples.nextCardPrayers(hanafi: false), ctaTitle: "Open the prayer walkthrough",
            onToggle: { _, _ in }, onNotStartedTap: { _ in }, onOpenWalkthrough: {}
        )
        let tracked = try trackings(of: card)
        #expect(tracked.count == 2)
        #expect(abs(tracked[0] - -0.02 * UsoolFont.Style.display.size) < 0.0001)
        #expect(abs(tracked[1] - -0.01 * UsoolFont.Style.titleM.size) < 0.0001)
    }

    @Test("the prayer time header: the headline run at -0.01 em, the caption run (no tracking) at the floor")
    func prayerTimeHeaderTitle() throws {
        let card = PrayerTimeCard(
            name: Samples.prayerNames[2], englishName: Samples.prayerEnglish[2],
            arabicName: Samples.prayerArabic[2], time: Samples.prayerTimes[2],
            window: Samples.prayerWindows[2], units: Samples.prayerUnits[2],
            firstTwoAloud: Samples.prayerAloud[2], isNext: false
        )
        let tracked = try trackings(of: card)
        #expect(abs(tracked[0] - -0.01 * UsoolFont.Style.headline.size) < 0.0001)
        #expect(tracked[1] == UsoolFont.ligatureFreeTracking)
    }

    @Test("a zero-tracked style gets the floor; otherwise the base is scaled by the exact ratio")
    func floorAndScaling() {
        #expect(UsoolTrackingModifier.tracking(base: 0, reference: 1000) == UsoolFont.ligatureFreeTracking)
        #expect(UsoolTrackingModifier.tracking(base: 0, reference: 1700) == UsoolFont.ligatureFreeTracking)
        #expect(abs(UsoolTrackingModifier.tracking(base: -0.44, reference: 1500) - -0.66) < 0.0001)
    }

    @Test("control: the old rule (never below the floor) would have made the display run positive")
    func control() {
        let base = -0.02 * UsoolFont.Style.display.size
        #expect(max(base, UsoolFont.ligatureFreeTracking) == UsoolFont.ligatureFreeTracking)
        #expect(UsoolTrackingModifier.tracking(base: base, reference: 1000) < 0)
    }
}
