import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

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
        Card(.tintGold) {
            HStack(spacing: UsoolSpace.scale[7]) {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                    UsoolText(verbatim: DhikrCounter.sampleKicker, style: .kicker, color: UsoolColor.Gold.s700)
                    UsoolText(verbatim: DhikrCounter.sampleLine, style: .bodyXS, weight: .semibold)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                DhikrCounterFace(count: 3, isPressed: false)
            }
        }
        .padding(22)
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

    @Test func holdsAtAX5() {
        assertSnapshot(of: counts(), name: "dhikrcounter_counts", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // Behaviour: the wrap rule lives on the counter, as a pure function, so the screen cannot get it wrong.

    @Test func theNextCountAddsOneAndWrapsToZeroAfterTen() {
        #expect(DhikrCounter.next(after: 0) == 1)
        #expect(DhikrCounter.next(after: 3) == 4)
        #expect(DhikrCounter.next(after: 9) == 10)
        #expect(DhikrCounter.next(after: 10) == 0)
    }

    @Test func aCountOutsideZeroToTenIsTreatedSafely() {
        #expect(DhikrCounter.next(after: 11) == 0)
        #expect(DhikrCounter.next(after: 500) == 0)
        #expect(DhikrCounter.next(after: -4) == 1)
    }

    @Test func everyTapReportsTheNextValueAndTheViewKeepsNoCountOfItsOwn() {
        var reported: [Int] = []
        let counter = DhikrCounter(count: 3, onCount: { reported.append($0) })
        counter.trigger()
        counter.trigger()
        #expect(reported == [4, 4])
        DhikrCounter(count: 10, onCount: { reported.append($0) }).trigger()
        #expect(reported == [4, 4, 0])
    }

    // Accessibility

    @Test func theValueIsReadAsNOfTen() {
        #expect(DhikrCounter(count: 3, onCount: { _ in }).accessibilityValue == "3 of 10")
        #expect(DhikrCounter(count: 0, onCount: { _ in }).accessibilityValue == "0 of 10")
        #expect(DhikrCounter(count: 10, onCount: { _ in }).accessibilityValue == "10 of 10")
        #expect(DhikrCounter(count: 99, onCount: { _ in }).accessibilityValue == "10 of 10")
    }

    @Test func theButtonIsLabelledAndShowsTheCountOverTen() {
        #expect(DhikrCounter.accessibilityLabelText == "Count one blessing")
        #expect(DhikrCounter.displayText(count: 3) == "3/10")
        #expect(DhikrCounter.displayText(count: 10) == "10/10")
        #expect(DhikrCounter.displayText(count: -2) == "0/10")
        #expect(DhikrCounter.traits.contains(.isButton))
    }

    @Test func theTargetIs56PointsAndNeverShrinksBelow44() {
        #expect(DhikrCounter.baseDiameter == 56)
        #expect(DhikrCounter.baseDiameter >= 44)
    }

    @Test func eachChangeOfCountGivesIncreaseFeedback() {
        #expect(DhikrCounter.feedback == .increase)
    }

    // Design

    @Test func goldRingWhiteFillAndDarkGoldText() {
        #expect(DhikrCounter.ringColor == UsoolColor.Brand.gold)
        #expect(DhikrCounter.fillColor == UsoolColor.Surface.card)
        #expect(DhikrCounter.textColor == UsoolColor.Gold.s700)
        #expect(DhikrCounter.ringWidth == 2)
    }

    @Test func theCountMeetsTextContrast() {
        #expect(Contrast.ratio(DhikrCounter.textColor, DhikrCounter.fillColor) >= 4.5)
    }
}
