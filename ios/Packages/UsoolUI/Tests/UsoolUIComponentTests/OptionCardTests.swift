import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("OptionCard")
struct OptionCardTests {
    private static let first = "I just took my shahadah"
    private static let firstSub = "Start with the essentials: wudu and prayer"
    private static let second = "I've been Muslim a few months"
    private static let secondSub = "Fill gaps in belief and worship"

    private func face(
        _ label: String = first, _ sub: String? = firstSub,
        selected: Bool = false, pressed: Bool = false, enabled: Bool = true
    ) -> OptionCardFace {
        OptionCardFace(label: label, subLabel: sub, isSelected: selected, isPressed: pressed, isEnabled: enabled)
    }

    private var pair: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            face(selected: true)
            face(Self.second, Self.secondSub)
        }
        .padding(22)
    }

    private var states: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            face(selected: true, pressed: true)
            face(pressed: true)
            face(enabled: false)
            face(selected: true, enabled: false)
            face(Self.second, nil)
        }
        .padding(22)
    }

    // Snapshots

    @Test func selectedAndUnselectedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: pair, name: "optioncard_pair", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: pair, name: "optioncard_pair", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedDisabledAndNoSubLabelStates() {
        assertSnapshot(of: states, name: "optioncard_states", devices: [.iPhone17, .iPhoneSE])
    }

    // Behaviour

    @Test func anEnabledCardRunsItsActionAndADisabledOneDoesNot() {
        var taps = 0
        OptionCard(label: Self.first, subLabel: nil, isSelected: false, action: { taps += 1 }).trigger()
        #expect(taps == 1)
        OptionCard(label: Self.first, subLabel: nil, isSelected: false, isEnabled: false, action: { taps += 1 })
            .trigger()
        #expect(taps == 1)
    }

    // Accessibility

    @Test func theSelectedCardCarriesTheSelectedTrait() {
        #expect(OptionCard.traits(isSelected: true).contains(.isSelected))
        #expect(OptionCard.traits(isSelected: true).contains(.isButton))
        #expect(!OptionCard.traits(isSelected: false).contains(.isSelected))
        #expect(OptionCard.traits(isSelected: false).contains(.isButton))
    }

    @Test func voiceOverReadsTheLabelThenTheSubLabel() {
        #expect(OptionCard.spokenText(label: Self.first, subLabel: Self.firstSub) == "\(Self.first), \(Self.firstSub)")
        #expect(OptionCard.spokenText(label: Self.first, subLabel: nil) == Self.first)
        #expect(OptionCard.spokenText(label: Self.first, subLabel: "") == Self.first)
    }

    @Test func theCardIsAtLeast44PointsTall() {
        #expect(OptionCard.minimumHeight >= 44)
    }

    // Design

    @Test func selectedHasATwoPointGreenBorderAndUnselectedAOnePointSubtleOne() {
        #expect(OptionCardPalette.borderWidth(isSelected: true, isEnabled: true) == 2)
        #expect(OptionCardPalette.border(isSelected: true, isEnabled: true) == UsoolColor.Brand.green)
        #expect(OptionCardPalette.borderWidth(isSelected: false, isEnabled: true) == 1)
        #expect(OptionCardPalette.border(isSelected: false, isEnabled: true) == UsoolColor.Border.default)
    }

    @Test func radioIsGreenWhenSelectedAndGreyWhenNot() {
        #expect(OptionCardPalette.radio(isSelected: true, isEnabled: true) == UsoolColor.Green.s700)
        #expect(OptionCardPalette.radio(isSelected: false, isEnabled: true) == UsoolColor.Border.radioOff)
    }

    @Test func textMeetsContrastOnTheCardInEveryState() {
        for enabled in [true, false] {
            let fill = OptionCardPalette.fill(isEnabled: enabled)
            #expect(Contrast.ratio(OptionCardPalette.label(isEnabled: enabled), fill) >= 4.5)
            #expect(Contrast.ratio(OptionCardPalette.subLabel(isEnabled: enabled), fill) >= 4.5)
        }
    }

    @Test func pressedDimsTo082OnlyWhenEnabled() {
        #expect(OptionCardStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(OptionCardStyle.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(OptionCardStyle.opacity(isPressed: true, isEnabled: false) == 1)
    }
}
