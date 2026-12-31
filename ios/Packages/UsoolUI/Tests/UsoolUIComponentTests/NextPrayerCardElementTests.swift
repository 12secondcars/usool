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

    /// G3-05: the app has no reviewed Arabic for the prayer names yet, so it passes none and the card draws no
    /// Arabic line (no empty element, nothing spoken in Arabic).
    @Test func withNoArabicNameTheCardDrawsNoArabicLine() throws {
        let withArabic = accessibilityNodes(of: card.padding(20))
        try #require(withArabic.contains { $0.label == Samples.prayerArabic[2] }, "positive control")
        let without = NextPrayerCard(
            kicker: "Next prayer", name: Samples.prayerNames[2], time: Samples.prayerTimes[2],
            arabicName: "", description: Samples.nextPrayerDescription,
            prayers: Samples.nextCardPrayers(), ctaTitle: "Open the prayer walkthrough",
            onToggle: { _, _ in }, onNotStartedTap: { _ in }, onOpenWalkthrough: {}
        )
        let nodes = accessibilityNodes(of: without.padding(20))
        #expect(nodes.count == withArabic.count - 1)
        #expect(!nodes.contains { ($0.label ?? "").isEmpty })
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
            // The element covers the words: as tall as the name over the time, and as wide as the tick, the gap and
            // the widest of the two.
            let type = SnapshotTextSize.ax3.dynamicType
            let name = LayoutMeasure.size(
                of: UsoolText(verbatim: prayer.name, style: .micro), width: nil, textSize: type
            )
            let time = LayoutMeasure.size(
                of: UsoolText(verbatim: prayer.time, style: .micro, weight: .regular), width: nil, textSize: type
            )
            let words = name.height + UsoolSpace.scale[1] + time.height
            #expect(node.frame.height >= words - 0.5, "\(prayer.name): \(node.frame.height) < words \(words)")
            let wide = PrayerTick.hitSize + PrayerTickRow.gap + max(name.width, time.width)
            #expect(node.frame.width >= wide - 0.5, "\(prayer.name): \(node.frame.width) is narrower than \(wide)")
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

    // MARK: The drawn circle is where the activation point says (G2-75, review M1)

    /// The smallest rectangle, in points, holding every pixel within 10 of `target` inside `area`.
    private func inkBounds(of target: PixelProbe.RGB, in area: CGRect, probe: PixelProbe) -> CGRect? {
        var minX = CGFloat.infinity, minY = CGFloat.infinity, maxX = -CGFloat.infinity, maxY = -CGFloat.infinity
        for row in Int(area.minY * probe.scale)..<Int(area.maxY * probe.scale) {
            for column in Int(area.minX * probe.scale)..<Int(area.maxX * probe.scale)
            where probe.color(column: column, row: row).distance(to: target) <= 10 {
                minX = min(minX, CGFloat(column) / probe.scale)
                maxX = max(maxX, CGFloat(column + 1) / probe.scale)
                minY = min(minY, CGFloat(row) / probe.scale)
                maxY = max(maxY, CGFloat(row + 1) / probe.scale)
            }
        }
        return minX.isFinite ? CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY) : nil
    }

    /// The centre of each prayer's drawn circle, found in a render of the card, against the element's activation
    /// point. The rectangle test above builds the tick from the frame with the same rule as the code, so it cannot
    /// see the tick move; this one reads the pixels. The ink is the gold disc (done) or the green ring (todo, and
    /// not started at its dimmed opacity over the card's own black), from the design tokens.
    private func circleCentresAgreeWithTheActivationPoints(_ size: SnapshotTextSize) throws {
        // Top-leading in the host, so the element frames and the render share one origin.
        let hosted = card.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        let probe = try #require(PixelProbe(card.padding(20), device: .iPhoneSE, textSize: size))
        let cardBlack = probe.color(x: 375 - 30, y: 30)
        let ring = PixelProbe.RGB(UsoolColor.Ring.todo)
        let notStartedRing = ring.blended(PrayerTickBody.notStartedOpacity, over: cardBlack)
        let gold = PixelProbe.RGB(UsoolColor.Brand.gold)

        struct Found {
            let prayer: NextPrayerCard.Prayer
            let frame: CGRect
            let point: CGPoint
        }
        let found = withAccessibilityElements(of: hosted, width: 375, textSize: size) { objects in
            Samples.nextCardPrayers().compactMap { prayer -> Found? in
                guard let object = objects.first(where: { $0.accessibilityLabel == prayer.spokenText }) else {
                    return nil
                }
                return Found(
                    prayer: prayer, frame: object.accessibilityPath?.bounds ?? object.accessibilityFrame,
                    point: object.accessibilityActivationPoint
                )
            }
        }
        #expect(found.count == 5, "an element is missing")
        for entry in found {
            let target =
                switch entry.prayer.state {
                case .done: gold
                case .todo: ring
                case .notStarted: notStartedRing
                }
            // Only the circle, not the words under it: the 44 pt hit area (and 2 pt) around the point.
            let area = entry.frame.intersection(
                CGRect(x: entry.point.x - 24, y: entry.point.y - 24, width: 48, height: 48)
            )
            guard let ink = inkBounds(of: target, in: area, probe: probe) else {
                Issue.record("\(entry.prayer.name): no circle ink in \(area)")
                continue
            }
            let centre = CGPoint(x: ink.midX, y: ink.midY)
            #expect(abs(ink.width - PrayerTick.diameter) <= 1.5, "\(entry.prayer.name): ink width \(ink.width)")
            #expect(
                abs(centre.x - entry.point.x) <= 1 && abs(centre.y - entry.point.y) <= 1,
                "\(entry.prayer.name): circle centre \(centre), activation point \(entry.point)"
            )
        }
    }

    @Test func theDrawnCircleIsCentredOnTheActivationPoint() throws {
        try circleCentresAgreeWithTheActivationPoints(.standard)
    }

    @Test func theDrawnCircleIsCentredOnTheActivationPointAtXXXLarge() throws {
        try circleCentresAgreeWithTheActivationPoints(.xxxLarge)
    }

    @Test func theDrawnCircleIsCentredOnTheActivationPointAtAX3() throws {
        try circleCentresAgreeWithTheActivationPoints(.ax3)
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
