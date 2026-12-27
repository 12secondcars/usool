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

    // MARK: Activation (H1, H2)

    /// What the card reported, in order.
    private final class Calls {
        var toggles: [String] = []
        var notStarted: [String] = []
    }

    private func recordingCard(_ calls: Calls) -> NextPrayerCard {
        NextPrayerCard(
            kicker: "Next prayer", name: Samples.prayerNames[2], time: Samples.prayerTimes[2],
            arabicName: Samples.prayerArabic[2], description: Samples.nextPrayerDescription,
            prayers: Samples.nextCardPrayers(), ctaTitle: "Open the prayer walkthrough",
            onToggle: { id, value in calls.toggles.append("\(id):\(value)") },
            onNotStartedTap: { calls.notStarted.append($0) }, onOpenWalkthrough: {}
        )
    }

    private func activate(_ size: SnapshotTextSize) throws {
        for prayer in Samples.nextCardPrayers() {
            let calls = Calls()
            let card = recordingCard(calls).padding(20)
            let activated = withAccessibilityElements(of: card, textSize: size) { objects in
                objects.first { $0.accessibilityLabel == prayer.spokenText }?.accessibilityActivate()
            }
            #expect(activated == true, "\(prayer.name) did not take the activation")
            switch prayer.state {
            case .todo:
                #expect(calls.toggles == ["\(prayer.id):true"] && calls.notStarted.isEmpty, "\(prayer.name)")
            case .done:
                #expect(calls.toggles == ["\(prayer.id):false"] && calls.notStarted.isEmpty, "\(prayer.name)")
            case .notStarted:
                #expect(calls.toggles.isEmpty && calls.notStarted == [prayer.id], "\(prayer.name)")
            }
        }
    }

    @Test func activatingAnElementDoesWhatATapOnItsTickDoes() throws { try activate(.standard) }

    @Test func activatingAnElementDoesWhatATapOnItsTickDoesAtAX3() throws { try activate(.ax3) }

    /// A finger, Switch Control's point mode and Voice Control all go to the element's activation point, and only the
    /// 44 pt tick takes a touch. So the point must be inside the tick: in the columns centred over the frame and at
    /// the top; in the rows at the leading edge and centred vertically.
    private func activationPointsAreInsideTheTick(_ size: SnapshotTextSize, stacked: Bool) throws {
        let half = PrayerTick.hitSize / 2
        struct Found {
            let name: String
            let frame: CGRect
            let point: CGPoint
        }
        let found = withAccessibilityElements(of: card.padding(20), textSize: size) { objects in
            Samples.nextCardPrayers().compactMap { prayer -> Found? in
                guard let object = objects.first(where: { $0.accessibilityLabel == prayer.spokenText }) else {
                    return nil
                }
                let frame = object.accessibilityPath?.bounds ?? object.accessibilityFrame
                return Found(name: prayer.name, frame: frame, point: object.accessibilityActivationPoint)
            }
        }
        #expect(found.count == 5, "an element is missing")
        for entry in found {
            let (name, frame, point) = (entry.name, entry.frame, entry.point)
            let tick =
                stacked
                ? CGRect(x: frame.minX, y: frame.midY - half, width: PrayerTick.hitSize, height: PrayerTick.hitSize)
                : CGRect(x: frame.midX - half, y: frame.minY, width: PrayerTick.hitSize, height: PrayerTick.hitSize)
            #expect(tick.contains(point), "\(name): point \(point) is outside the tick \(tick) of \(frame)")
        }
    }

    @Test func theActivationPointIsInsideTheTickInColumns() throws {
        try activationPointsAreInsideTheTick(.standard, stacked: false)
    }

    @Test func theActivationPointIsInsideTheTickInColumnsAtXXXLarge() throws {
        try activationPointsAreInsideTheTick(.xxxLarge, stacked: false)
    }

    @Test func theActivationPointIsInsideTheTickInRows() throws {
        try activationPointsAreInsideTheTick(.ax3, stacked: true)
    }
}
