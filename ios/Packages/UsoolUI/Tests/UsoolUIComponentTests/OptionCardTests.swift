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
        OptionCard(label: Self.first, subLabel: nil, isSelected: false, action: { taps += 1 })
            .trigger(environmentEnabled: true)
        #expect(taps == 1)
        OptionCard(label: Self.first, subLabel: nil, isSelected: false, isEnabled: false, action: { taps += 1 })
            .trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    // An ancestor's `.disabled(true)` reaches the card as `isEnabled == false` in its environment; the action the
    // button calls checks it, so the action does not run wherever the card is hosted.
    @Test func aCardDoesNotFireItsActionWhenAnAncestorIsDisabled() {
        var taps = 0
        let card = OptionCard(label: Self.first, subLabel: Self.firstSub, isSelected: false, action: { taps += 1 })
        card.trigger(environmentEnabled: false)
        #expect(taps == 0)
        // Positive control: the same card fires when nothing disables it.
        card.trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    // The drawn state of a real card follows `.disabled` alone: it matches the face drawn disabled.
    @Test func aDisabledCardDrawsLikeTheDisabledFaceWhetherTheFlagOrAnAncestorDisablesIt() throws {
        func card(isEnabled: Bool = true) -> OptionCard {
            OptionCard(
                label: Self.first, subLabel: Self.firstSub, isSelected: true, isEnabled: isEnabled, action: {}
            )
        }
        let disabledFace = face(Self.first, Self.firstSub, selected: true, enabled: false)
        let drawnFace = try #require(RenderedPixels(of: disabledFace))
        let byFlag = try #require(RenderedPixels(of: card(isEnabled: false)))
        let byAncestor = try #require(RenderedPixels(of: card().disabled(true)))
        let enabled = try #require(RenderedPixels(of: card()))
        #expect(byFlag.differingShare(from: drawnFace) == 0)
        #expect(byAncestor.differingShare(from: drawnFace) == 0)
        #expect(enabled.differingShare(from: drawnFace) > 0.001, "positive control")
    }

    // Accessibility

    @Test func theSelectedCardCarriesTheSelectedTrait() {
        #expect(ChoiceControl.traits(isSelected: true).contains(.isSelected))
        #expect(ChoiceControl.traits(isSelected: true).contains(.isButton))
        #expect(!ChoiceControl.traits(isSelected: false).contains(.isSelected))
        #expect(ChoiceControl.traits(isSelected: false).contains(.isButton))
    }

    @Test func voiceOverReadsTheLabelThenTheSubLabel() {
        #expect(OptionCard.spokenText(label: Self.first, subLabel: Self.firstSub) == "\(Self.first), \(Self.firstSub)")
        #expect(OptionCard.spokenText(label: Self.first, subLabel: nil) == Self.first)
        #expect(OptionCard.spokenText(label: Self.first, subLabel: "") == Self.first)
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theCardIsAtLeast64PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        for sub in [nil, Self.firstSub] {
            let card = OptionCard(label: "Short", subLabel: sub, isSelected: false, action: {})
            let fitted = fittedSize(of: card, width: 375, textSize: size)
            #expect(fitted.height >= 64, "sub-label \(sub != nil) at \(size): \(fitted.height)")
            #expect(fitted.width == 375)
        }
    }

    @Test func aCardInsideADisabledAncestorDrawsTheDisabledState() {
        assertSnapshot(
            of: VStack(spacing: UsoolSpace.scale[5]) {
                OptionCard(label: Self.first, subLabel: Self.firstSub, isSelected: true, action: {})
                OptionCard(label: Self.second, subLabel: Self.secondSub, isSelected: false, action: {})
            }
            .padding(22)
            .disabled(true),
            name: "optioncard_disabled_by_ancestor", devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Design

    @Test func selectedHasATwoPointGreenBorderAndUnselectedAOnePointSubtleOne() {
        #expect(OptionCardPalette.borderWidth(isSelected: true) == 2)
        #expect(OptionCardPalette.border(isSelected: true, isEnabled: true) == UsoolColor.Brand.green)
        #expect(OptionCardPalette.borderWidth(isSelected: false) == 1)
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
            #expect(Contrast.ratio(OptionCardPalette.subLabel, fill) >= 4.5)
        }
    }

    @Test func pressedDimsTo082OnlyWhenEnabled() {
        #expect(OptionCardStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(OptionCardStyle.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(OptionCardStyle.opacity(isPressed: true, isEnabled: false) == 1)
    }
}
