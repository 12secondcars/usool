import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// G2-75. The printed name and time under a tick were hidden from the accessibility tree, so the audit reported them
/// as "potentially inaccessible text". Each prayer is now one element that covers the tick and the words under it.
@MainActor
@Suite("NextPrayerCard elements")
struct NextPrayerCardElementTests {
    private typealias Samples = PreviewSamples

    private var card: NextPrayerCard {
        NextPrayerCard(
            kicker: "Next prayer", name: Samples.prayerNames[2], time: Samples.prayerTimes[2],
            arabicName: Samples.prayerArabic[2], description: Samples.nextPrayerDescription,
            prayers: Samples.nextCardPrayers(), ctaTitle: "Open the prayer walkthrough",
            onToggle: { _, _ in }, onNotStartedTap: { _ in }, onOpenWalkthrough: {}
        )
    }

    @Test func eachPrayerIsOneElementThatCoversTheTickAndThePrintedWords() throws {
        let nodes = accessibilityNodes(of: card.padding(20))
        for prayer in Samples.nextCardPrayers() {
            let matches = nodes.filter { $0.label == prayer.spokenText }
            let node = try #require(matches.first, "no element says '\(prayer.spokenText)'")
            #expect(matches.count == 1)
            #expect(node.traits.contains(.button))
            #expect(node.traits.contains(.selected) == (prayer.state == .done))
            // The tick is 44 pt; the words under it are inside the element, so it is taller.
            #expect(node.frame.height > PrayerTick.hitSize + 10, "\(prayer.name): \(node.frame)")
        }
    }

    @Test func theWordsUnderATickAreNotElementsOfTheirOwn() {
        let nodes = accessibilityNodes(of: card.padding(20))
        for prayer in Samples.nextCardPrayers() {
            #expect(!nodes.contains { $0.label == prayer.name }, "\(prayer.name) is read twice")
            #expect(!nodes.contains { $0.label == prayer.time }, "\(prayer.time) is read twice")
        }
    }

    @Test func atAccessibilitySizesTheRowsAreElementsToo() throws {
        let nodes = accessibilityNodes(of: card.padding(20), textSize: .ax3)
        for prayer in Samples.nextCardPrayers() {
            let node = try #require(nodes.first { $0.label == prayer.spokenText })
            #expect(node.traits.contains(.button))
        }
    }
}
