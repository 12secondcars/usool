import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// A class whose bundle is the test bundle, which holds no `DhikrCounter.value` key.
private final class BundleToken {}

@MainActor
@Suite("DhikrCounter")
struct DhikrCounterTests {
    private func counts(pressed: Bool = false) -> some View {
        // The discs grow with the text, so at accessibility sizes they stack instead of running off the screen.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: UsoolSpace.scale[8]) {
                DhikrCounterFace(count: 0, isPressed: pressed)
                DhikrCounterFace(count: 3, isPressed: pressed)
                DhikrCounterFace(count: 10, isPressed: pressed)
            }
            VStack(spacing: UsoolSpace.scale[8]) {
                DhikrCounterFace(count: 0, isPressed: pressed)
                DhikrCounterFace(count: 3, isPressed: pressed)
                DhikrCounterFace(count: 10, isPressed: pressed)
            }
        }
        .padding(22)
    }

    /// The card around the counter on Today, with the copy passed in as the screen will.
    private var inCard: some View {
        DailyRemembranceCardSample { DhikrCounterFace(count: 3, isPressed: false) }
            .padding(22)
    }

    /// A disc at the left edge of the render, so its pixels are at known points.
    private func leftDisc(count: Int) -> some View {
        DhikrCounterFace(count: count, isPressed: false).frame(maxWidth: .infinity, alignment: .leading)
    }

    // Snapshots

    @Test func zeroThreeAndTenAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: counts(), name: "dhikrcounter_counts", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedAtDefault() {
        assertSnapshot(
            of: counts(pressed: true), name: "dhikrcounter_pressed", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func insideTheDailyRemembranceCardAtDefaultOnBothWidths() {
        assertSnapshot(of: inCard, name: "dhikrcounter_card", sizes: [.standard], devices: [.iPhone17, .iPhoneSE])
    }

    // The row stacks at accessibility sizes (03 §8): the counter drops under the text.
    @Test func theRemembranceCardStacksAtAX3AndAX5OnBothWidths() {
        assertSnapshot(of: inCard, name: "dhikrcounter_card", sizes: [.ax3, .ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: counts(), name: "dhikrcounter_counts", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // Behaviour: the counter shows the count it is given and reports taps. The wrap rule is not here.

    @Test func aTapRunsTheActionOnce() {
        var taps = 0
        var token = 0
        DhikrCounter.press(taps: &token, action: { taps += 1 })
        #expect(taps == 1)
    }

    // The haptic follows taps and nothing else (03 §6, QA §4.4): `feedbackTrigger` takes the taps alone, so a count
    // that changes by itself (a saved count loading, the midnight reset, "Reset progress") cannot move it. Whether
    // the view hands this to `sensoryFeedback(trigger:)` is confirmed by reading the code and by the device pass
    // (H-37); SwiftUI exposes no way to read a modifier's trigger from a test.
    @Test func aTapChangesTheFeedbackTrigger() {
        var token = 0
        let before = DhikrCounter.feedbackTrigger(taps: token)
        DhikrCounter.press(taps: &token, action: {})
        #expect(DhikrCounter.feedbackTrigger(taps: token) != before, "a tap")
    }

    @Test func everyTapChangesTheTriggerAgain() {
        var token = 0
        var seen: Set<Int> = [DhikrCounter.feedbackTrigger(taps: token)]
        for _ in 0..<12 {
            DhikrCounter.press(taps: &token, action: {})
            seen.insert(DhikrCounter.feedbackTrigger(taps: token))
        }
        #expect(seen.count == 13)
    }

    @Test func theFeedbackIsTheIncreaseHaptic() {
        #expect(DhikrCounter.feedback == SensoryFeedback.increase)
        // Positive control: the comparison tells one feedback from another.
        #expect(DhikrCounter.feedback != SensoryFeedback.success)
    }

    // What it draws is clamped to 0...10, so a bad input cannot show "13/10".
    @Test func aCountOutsideZeroToTenDrawsLikeTheNearestEnd() throws {
        let drawnTooHigh = try #require(PixelProbe(leftDisc(count: 13)))
        let drawnTen = try #require(PixelProbe(leftDisc(count: 10)))
        let drawnTwelve = try #require(PixelProbe(leftDisc(count: 12)))
        let drawnTooLow = try #require(PixelProbe(leftDisc(count: -2)))
        let drawnZero = try #require(PixelProbe(leftDisc(count: 0)))
        let drawnThree = try #require(PixelProbe(leftDisc(count: 3)))
        #expect(drawnTooHigh.differingShare(from: drawnTen) == 0)
        #expect(drawnTwelve.differingShare(from: drawnTen) == 0)
        #expect(drawnTooLow.differingShare(from: drawnZero) == 0)
        // Positive control: different counts do draw differently.
        #expect(drawnThree.differingShare(from: drawnTen) > 0.001)
    }

    @Test func theDrawnTextIsNOverTen() {
        #expect(DhikrCounter.displayText(count: 3) == "3/10")
        #expect(DhikrCounter.displayText(count: 10) == "10/10")
        #expect(DhikrCounter.displayText(count: 13) == "10/10")
        #expect(DhikrCounter.displayText(count: -2) == "0/10")
    }

    // Accessibility

    private var counterView: some View {
        DhikrCounter(count: 3, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
    }

    // Read from what the hosted view attaches, not from the constant the view also reads.
    @Test func theViewCarriesTheButtonTraitTheLabelAndTheValue() throws {
        let nodes = accessibilityNodes(of: counterView)
        let node = try #require(nodes.first { $0.label == DhikrCounter.sampleLabel }, "nodes: \(nodes)")
        #expect(node.traits.contains(.button), "traits \(node.traits)")
        #expect(node.value == "3 of 10")
        #expect(nodes.count == 1, "one element, not a button and a separate label: \(nodes)")
    }

    // Positive control: the reader sees a trait that is there and does not invent one that is not.
    @Test func theReaderSeesATraitOnlyWhenTheViewAttachesIt() throws {
        let header = try #require(
            accessibilityNodes(of: Text(verbatim: "Heading").accessibilityAddTraits(.isHeader)).first
        )
        #expect(header.traits.contains(.header))
        #expect(!header.traits.contains(.button))
        let plain = try #require(accessibilityNodes(of: Text(verbatim: "Plain")).first)
        #expect(!plain.traits.contains(.header))
    }

    @Test func theValueIsReadAsNOfTenAndClamped() {
        let locale = SnapshotSettings.locale
        #expect(DhikrCounter.spokenValue(count: 3, locale: locale) == "3 of 10")
        #expect(DhikrCounter.spokenValue(count: 0, locale: locale) == "0 of 10")
        #expect(DhikrCounter.spokenValue(count: 10, locale: locale) == "10 of 10")
        #expect(DhikrCounter.spokenValue(count: 99, locale: locale) == "10 of 10")
        #expect(DhikrCounter.spokenValue(count: -1, locale: locale) == "0 of 10")
    }

    @Test func theLabelIsTheCallersAndIsNotInTheCatalog() throws {
        let counter = DhikrCounter(count: 3, accessibilityLabel: DhikrCounter.sampleLabel, action: {})
        #expect(counter.spokenLabel == DhikrCounter.sampleLabel)
        #expect(DhikrCounter(count: 3, accessibilityLabel: "Another label", action: {}).spokenLabel == "Another label")
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(!CatalogReader.contains(DhikrCounter.sampleLabel, in: catalog))
        // Positive control: the check finds a string that is there.
        #expect(CatalogReader.contains("Progress", in: catalog))
    }

    @Test func theCountsSpokenValueHasAKeyStyleCatalogKeyWithTheSameWords() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(CatalogReader.value(for: "DhikrCounter.value", in: catalog) == "%1$lld of %2$lld")
        #expect(!CatalogReader.contains("Blessings counted: %lld of %lld", in: catalog))
        // The shared position key is still ChipGroup's alone.
        #expect(CatalogReader.value(for: "%lld of %lld", in: catalog) == "%1$lld of %2$lld")
    }

    // A failed lookup (a bundle without the key) still speaks the numbers, never the key.
    @Test func aFailedLookupStillSpeaksTheNumbersAndNotTheKey() {
        let empty = Bundle(for: BundleToken.self)
        let locale = SnapshotSettings.locale
        #expect(DhikrCounter.spokenValue(count: 3, locale: locale, bundle: empty) == "3 of 10")
        #expect(DhikrCounter.spokenValue(count: 12, locale: locale, bundle: empty) == "10 of 10")
        // Positive control: the lookup does use the catalog when the key is there.
        #expect(DhikrCounter.spokenValue(count: 3, locale: locale, bundle: .module) == "3 of 10")
    }

    @Test func theTargetIsAtLeast56PointsAtEveryTextSize() {
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility3, .accessibility5] {
            let disc = DhikrCounterFace(count: 10, isPressed: false).environment(\.dynamicTypeSize, size)
            let fitted = fittedSize(of: disc)
            #expect(fitted.width >= 56 && fitted.height >= 56, "\(size): \(fitted)")
            #expect(fitted.width == fitted.height, "\(size) stays round: \(fitted)")
        }
    }

    @Test func theDiscNeverDropsBelow56AtTheSmallestSizeAndGrowsAtTheLargest() {
        func side(_ size: DynamicTypeSize) -> CGFloat {
            fittedSize(of: DhikrCounterFace(count: 10, isPressed: false).environment(\.dynamicTypeSize, size)).width
        }
        #expect(side(.xSmall) == 56)
        #expect(side(.large) == 56)
        #expect(side(.accessibility5) > side(.large))
    }

    // Design, read from what is drawn

    @Test func goldRingWhiteFillAndDarkGoldText() throws {
        let drawn = try #require(PixelProbe(leftDisc(count: 3)))
        let ring = drawn.color(x: 28, y: 1)
        let fill = drawn.color(x: 28, y: 6)
        let text = drawn.nearest(to: .init(UsoolColor.Gold.s700), in: CGRect(x: 10, y: 18, width: 36, height: 20))
        #expect(ring.distance(to: .init(UsoolColor.Brand.gold)) <= 2, "ring \(ring)")
        #expect(fill.distance(to: .init(UsoolColor.Surface.card)) <= 2, "fill \(fill)")
        #expect(text.distance(to: .init(UsoolColor.Gold.s700)) <= 2, "text \(text)")
        // The ring is 2 pt: gold at 1.5 pt, fill again by 2.5 pt.
        #expect(drawn.color(x: 28, y: 1.5).distance(to: .init(UsoolColor.Brand.gold)) <= 2)
        #expect(drawn.color(x: 28, y: 2.5).distance(to: .init(UsoolColor.Surface.card)) <= 2)
    }

    @Test func theDrawnCountMeetsTextContrastOnTheDrawnFill() throws {
        let drawn = try #require(PixelProbe(leftDisc(count: 3)))
        let text = drawn.nearest(to: .init(UsoolColor.Gold.s700), in: CGRect(x: 10, y: 18, width: 36, height: 20))
        #expect(text.contrast(with: drawn.color(x: 28, y: 6)) >= 4.5)
    }
}
