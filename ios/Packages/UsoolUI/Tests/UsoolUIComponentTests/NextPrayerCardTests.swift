import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NextPrayerCard")
struct NextPrayerCardTests {
    private typealias Samples = PreviewSamples

    private func card(
        hanafi: Bool = false, onToggle: @escaping (String, Bool) -> Void = { _, _ in },
        onNotStartedTap: @escaping (String) -> Void = { _ in }, onOpen: @escaping () -> Void = {}
    ) -> NextPrayerCard {
        NextPrayerCard(
            kicker: "Next prayer", name: Samples.prayerNames[2],
            time: hanafi ? Samples.hanafiAsrTime : Samples.prayerTimes[2], arabicName: Samples.prayerArabic[2],
            description: hanafi ? Samples.nextPrayerDescriptionHanafi : Samples.nextPrayerDescription,
            prayers: Samples.nextCardPrayers(hanafi: hanafi), ctaTitle: "Open the prayer walkthrough",
            onToggle: onToggle, onNotStartedTap: onNotStartedTap, onOpenWalkthrough: onOpen
        )
    }

    private func noLocation(
        onUse: @escaping () -> Void = {}, onCity: @escaping () -> Void = {}
    ) -> NextPrayerCard {
        NextPrayerCard(
            kicker: "Next prayer",
            noLocation: .init(
                title: Samples.noLocationTitle, message: Samples.noLocationBody,
                primaryTitle: Samples.noLocationUseLocation, secondaryTitle: Samples.noLocationChooseCity
            ),
            onUseLocation: onUse, onChooseCity: onCity
        )
    }

    // MARK: Snapshots

    @Test func standardAtDefaultAndAX3() {
        assertSnapshot(of: card().padding(20), name: "nextprayer_standard", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func hanafiAsrAtDefaultAndAX3() {
        assertSnapshot(of: card(hanafi: true).padding(20), name: "nextprayer_hanafi", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func noLocationAtDefaultAndAX3() {
        assertSnapshot(of: noLocation().padding(20), name: "nextprayer_nolocation", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func atAX5OnBothPhones() {
        assertSnapshot(
            of: card().padding(20), name: "nextprayer_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: noLocation().padding(20), name: "nextprayer_nolocation_ax5", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // MARK: Closures

    @Test("G2-03 each tick reports its own prayer and the new state through the closure")
    func tickWiring() {
        var toggled: [String] = []
        var notStarted: [String] = []
        let sut = card(
            onToggle: { id, value in toggled.append("\(id):\(value)") },
            onNotStartedTap: { notStarted.append($0) }
        )
        for tick in sut.tickViews { tick.trigger() }
        // Fajr and Zuhr are done (they report false), ʿAsr is next (true); Maghrib and ʿIshaʾ have not started,
        // so they never toggle and report through the not-started closure with their own id.
        #expect(toggled == ["Fajr:false", "Zuhr:false", "ʿAsr:true"])
        #expect(notStarted == ["Maghrib", "ʿIshaʾ"])
    }

    @Test("G2-03 the call to action opens the walkthrough")
    func ctaFires() {
        var opened = 0
        card(onOpen: { opened += 1 }).openWalkthrough()
        #expect(opened == 1)
    }

    @Test("G2-03 no location: no prayer times, and both actions fire through closures")
    func noLocationActions() {
        var used = 0
        var chose = 0
        let sut = noLocation(onUse: { used += 1 }, onCity: { chose += 1 })
        #expect(sut.isNoLocation)
        #expect(sut.tickViews.isEmpty)
        #expect(card().tickViews.count == 5, "positive control: a card with a location has its five ticks")
        sut.useLocation()
        sut.chooseCity()
        #expect(used == 1 && chose == 1)
        #expect(!card().isNoLocation)
    }

    // MARK: What the card shows and says

    @Test("G2-03 the Hanafi card shows the approved Hanafi description and says the Hanafi time")
    func hanafiCardShowsAndSays() {
        let hanafi = card(hanafi: true)
        let shown = ViewProbe(hanafi).textLeaves.map(\.string)
        #expect(shown.contains(Samples.nextPrayerDescriptionHanafi))
        #expect(!shown.contains(Samples.nextPrayerDescription))
        let spoken = ViewProbe(hanafi).nonEmptyAttachments.compactMap(\.label)
        #expect(spoken.contains("ʿAsr, 3:01 PM"))
        #expect(hanafi.tickViews.map { ViewProbe($0).nonEmptyAttachments.compactMap(\.label) }[2] == [
            "ʿAsr, 3:01 PM, not marked yet. Double-tap to mark as prayed.",
        ])
    }

    @Test("G2-03 the standard card shows the standard description and the standard time")
    func standardCardShowsAndSays() {
        let standard = card()
        let shown = ViewProbe(standard).textLeaves.map(\.string)
        #expect(shown.contains(Samples.nextPrayerDescription))
        #expect(!shown.contains(Samples.nextPrayerDescriptionHanafi))
        #expect(ViewProbe(standard).nonEmptyAttachments.compactMap(\.label).contains("ʿAsr, 2:24 PM"))
    }

    // MARK: Five stops

    /// What VoiceOver can reach, read from the accessibility tree the hosted view builds: the tick's own sentence is on
    /// the element that covers the tick and the words under it (G2-75), and the tick inside it is hidden, so the
    /// sentence is read once. The element is an overlay that reads its own size (`GeometryReader`), which a probe of
    /// the view value cannot see into, so the tree is read instead.
    private func spokenLabels(of view: some View, textSize: SnapshotTextSize = .standard) -> [String] {
        accessibilityNodes(of: view.padding(20), textSize: textSize).compactMap(\.label)
    }

    @Test("A11Y-3 five prayers are five VoiceOver stops, and nothing printed under a tick is spoken")
    func fiveStopsInTheColumns() {
        let ticks = card().tickViews
        let columns = PrayerTickList(ticks: ticks, prayers: Samples.nextCardPrayers(), isStacked: false).columns
        #expect(columns.count == 5)
        let labels = spokenLabels(
            of: PrayerTickList(ticks: ticks, prayers: Samples.nextCardPrayers(), isStacked: false)
        )
        #expect(labels == [
            Samples.prayerSpokenDone[0], Samples.prayerSpokenDone[1], Samples.prayerSpokenTodo[2],
            Samples.prayerSpokenNotStarted[3], Samples.prayerSpokenNotStarted[4],
        ])
        for column in columns {
            let texts = ViewProbe(column).textLeaves
            #expect(texts.count == 2, "name and time are drawn")
            #expect(texts.allSatisfy { $0.isHiddenFromVoiceOver }, "but neither is a VoiceOver stop")
        }
    }

    @Test("A11Y-3 the stacked rows are five stops too")
    func fiveStopsInTheRows() {
        let rows = PrayerTickList(ticks: card().tickViews, prayers: Samples.nextCardPrayers(), isStacked: true).rows
        #expect(rows.count == 5)
        let labels = spokenLabels(
            of: PrayerTickList(ticks: card().tickViews, prayers: Samples.nextCardPrayers(), isStacked: true),
            textSize: .ax3
        )
        #expect(labels.count == 5)
        #expect(labels == Samples.nextCardPrayers().map(\.spokenText))
        for row in rows {
            let texts = ViewProbe(row).textLeaves
            #expect(texts.count == 2)
            #expect(texts.allSatisfy { $0.isHiddenFromVoiceOver })
        }
    }

    @Test("A11Y-3 the selected trait is on the done ticks only")
    func selectedOnDoneTicks() {
        let selected = card().tickViews.map { tick in
            ViewProbe(tick).nonEmptyAttachments.contains { $0.has(.isSelected) }
        }
        #expect(selected == [true, true, false, false, false])
    }

    // MARK: Large text

    private static let widthOnSmallPhone: CGFloat = 375 - 2 * 20 - 2 * UsoolSpace.scale[9]

    @Test("A11Y-5 the ticks stack from the first accessibility size and sit in one row below it")
    func stacking() {
        #expect(!NextPrayerCard.isStacked(for: .large))
        #expect(!NextPrayerCard.isStacked(for: .xxxLarge))
        #expect(NextPrayerCard.isStacked(for: .accessibility1))
        #expect(NextPrayerCard.isStacked(for: .accessibility5))
    }

    @Test("A11Y-5 at AX3 and AX5 on a 375 pt phone every name and time stays whole on its line, even Maghrib")
    func noWordBreaksMidWord() {
        let prayers = Samples.nextCardPrayers()
        let ticks = card().tickViews
        for textSize in [DynamicTypeSize.accessibility3, .accessibility5] {
            for (tick, prayer) in zip(ticks, prayers) {
                let row = PrayerTickRow(tick: tick, name: prayer.name, time: prayer.time)
                let name = LayoutMeasure.size(
                    of: UsoolText(verbatim: prayer.name, style: .micro), width: nil, textSize: textSize
                )
                let time = LayoutMeasure.size(
                    of: UsoolText(verbatim: prayer.time, style: .micro, weight: .regular), width: nil,
                    textSize: textSize
                )
                let room = Self.widthOnSmallPhone - PrayerTick.hitSize - PrayerTickRow.gap
                #expect(name.width <= room && time.width <= room, "\(prayer.name) at \(textSize)")
                // If a word had to break, the row would be taller than its two single lines.
                let size = LayoutMeasure.size(of: row, width: Self.widthOnSmallPhone, textSize: textSize)
                let expected = max(PrayerTick.hitSize, name.height + UsoolSpace.scale[1] + time.height)
                #expect(abs(size.height - expected) < 1, "\(prayer.name) at \(textSize): \(size.height) vs \(expected)")
            }
        }
    }

    @Test("A11Y-1 stacked rows are at least 8 pt apart: the token, and the measured height of the stack")
    func rowsAreEightPointsApart() {
        #expect(NextPrayerCard.stackedRowSpacing == UsoolSpace.scale[4])
        #expect(NextPrayerCard.stackedRowSpacing >= 8)
        let prayers = Samples.nextCardPrayers()
        let ticks = card().tickViews
        let list = PrayerTickList(ticks: ticks, prayers: prayers, isStacked: true)
        let textSize = DynamicTypeSize.accessibility3
        let listHeight = LayoutMeasure.size(of: list, width: Self.widthOnSmallPhone, textSize: textSize).height
        let rowHeights = list.rows.map {
            LayoutMeasure.size(of: $0, width: Self.widthOnSmallPhone, textSize: textSize).height
        }
        #expect(abs(listHeight - (rowHeights.reduce(0, +) + 4 * NextPrayerCard.stackedRowSpacing)) < 1)
        // Each row holds a 44 pt target, so the gap between two neighbouring targets is at least the spacing.
        #expect(rowHeights.allSatisfy { $0 >= PrayerTick.hitSize })
    }

    @Test("A11Y-6 the text on black keeps 4.5:1")
    func contrast() {
        #expect(Contrast.ratio(UsoolColor.Text.onDarkMuted, UsoolColor.Brand.black) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Brand.gold, UsoolColor.Brand.black) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Brand.white) >= 4.5)
    }
}
