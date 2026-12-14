import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NextPrayerCard")
struct NextPrayerCardTests {
    private typealias Samples = PreviewSamples

    private static func prayers(done: Int = 2, nextIndex: Int = 2) -> [NextPrayerCard.Prayer] {
        (0..<5).map { index in
            NextPrayerCard.Prayer(
                id: Samples.prayerNames[index], name: Samples.prayerNames[index],
                time: Samples.prayerShortTimes[index], isDone: index < done, isFuture: index > nextIndex
            )
        }
    }

    private func card(
        time: String = Samples.prayerTimes[2], description: String = Samples.nextPrayerDescription,
        onToggle: @escaping (String, Bool) -> Void = { _, _ in }, onOpen: @escaping () -> Void = {}
    ) -> NextPrayerCard {
        NextPrayerCard(
            kicker: "Next prayer", name: Samples.prayerNames[2], time: time, arabicName: Samples.prayerArabic[2],
            description: description, prayers: Self.prayers(), ctaTitle: "Open the prayer walkthrough",
            onToggle: onToggle, onOpenWalkthrough: onOpen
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

    @Test func standardAtDefaultAndAX3() {
        assertSnapshot(of: card().padding(20), name: "nextprayer_standard", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func hanafiAsrAtDefaultAndAX3() {
        let view = card(time: Samples.hanafiAsrTime, description: Samples.nextPrayerDescriptionHanafi).padding(20)
        assertSnapshot(of: view, name: "nextprayer_hanafi", devices: [.iPhone17, .iPhoneSE])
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

    @Test("G2-03 each tick reports its own prayer and the new state through the closure")
    func tickWiring() {
        var received: [String] = []
        let sut = card(onToggle: { id, value in received.append("\(id):\(value)") })
        for tick in sut.tickViews { tick.trigger() }
        // Fajr and Zuhr are done (so they report false), ʿAsr is next (true); Maghrib and ʿIshaʾ are future (silent).
        #expect(received == ["Fajr:false", "Zuhr:false", "ʿAsr:true"])
    }

    @Test("G2-03 there are five ticks, with the done ones selected and the future ones disabled")
    func tickStates() {
        let ticks = card().tickViews
        #expect(ticks.count == 5)
        #expect(ticks.map { $0.traits.contains(.isSelected) } == [true, true, false, false, false])
        #expect(ticks.map(\.isEnabled) == [true, true, true, false, false])
    }

    @Test("G2-03 the call to action opens the walkthrough")
    func ctaFires() {
        var opened = 0
        card(onOpen: { opened += 1 }).openWalkthrough()
        #expect(opened == 1)
    }

    @Test("G2-03 the Hanafi description is shown as given: the card composes no ruling")
    func descriptionIsAnInput() {
        #expect(card(description: "Any text").description == "Any text")
        #expect(card(time: "3:01 PM").time == "3:01 PM")
    }

    @Test("G2-03 no location: no prayer times, and both actions fire through closures")
    func noLocationActions() {
        var used = 0
        var chose = 0
        let sut = noLocation(onUse: { used += 1 }, onCity: { chose += 1 })
        #expect(sut.isNoLocation)
        #expect(sut.tickViews.isEmpty)
        sut.useLocation()
        sut.chooseCity()
        #expect(used == 1 && chose == 1)
        #expect(!card().isNoLocation)
    }

    @Test("A11Y-5 the five ticks sit in one row at the default size and stack from AX1")
    func stacking() {
        #expect(!NextPrayerCard.isStacked(for: .large))
        #expect(!NextPrayerCard.isStacked(for: .xxxLarge))
        #expect(NextPrayerCard.isStacked(for: .accessibility1))
        #expect(NextPrayerCard.isStacked(for: .accessibility5))
    }

    @Test("A11Y-6 the text on black keeps 4.5:1")
    func contrast() {
        #expect(Contrast.ratio(UsoolColor.Text.onDarkMuted, UsoolColor.Brand.black) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Brand.gold, UsoolColor.Brand.black) >= 4.5)
        #expect(Contrast.ratio(UsoolColor.Green.s700, UsoolColor.Brand.white) >= 4.5)
    }
}
