import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// A screen's own choice type: the group is generic over it.
private enum School: String, Hashable, Sendable {
    case hanafi, maliki, shafii, hanbali, unsure
}

@MainActor
@Suite("Chip")
struct ChipTests {
    private static let options: [ChipGroup<School>.Option] = [
        .init(id: .hanafi, label: "Hanafi", school: .hanafi),
        .init(id: .maliki, label: "Maliki", school: .maliki),
        .init(id: .shafii, label: "Shafiʿi", school: .shafii),
        .init(id: .hanbali, label: "Hanbali", school: .hanbali),
        .init(id: .unsure, label: "Not sure yet", school: .unsure),
    ]

    private func group(selection: School?, isEnabled: Bool = true) -> some View {
        ChipGroup(
            options: Self.options, selection: selection, accessibilityLabel: "School of law",
            isEnabled: isEnabled, onSelect: { _ in }
        )
        .padding(20)
    }

    private var states: some View {
        VStack(alignment: .leading, spacing: 12) {
            ChipFace(label: "Unselected", school: nil, isSelected: false, isPressed: false, isEnabled: true)
            ChipFace(label: "Selected", school: nil, isSelected: true, isPressed: false, isEnabled: true)
            ChipFace(label: "Pressed", school: .hanafi, isSelected: true, isPressed: true, isEnabled: true)
            ChipFace(label: "Pressed", school: nil, isSelected: false, isPressed: true, isEnabled: true)
            ChipFace(label: "Disabled", school: nil, isSelected: false, isPressed: false, isEnabled: false)
            ChipFace(label: "Disabled selected", school: nil, isSelected: true, isPressed: false, isEnabled: false)
        }
        .padding(20)
    }

    // Snapshots

    @Test func groupWithEachSchoolSelectedAtDefaultAndAX3OnBothWidths() {
        for option in Self.options {
            assertSnapshot(
                of: group(selection: option.id), name: "chipgroup_\(option.id.rawValue)",
                devices: [.iPhone17, .iPhoneSE]
            )
        }
    }

    @Test func groupWithNothingSelected() {
        assertSnapshot(of: group(selection: nil), name: "chipgroup_none", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func groupWrapsWithoutClippingAtAX5() {
        assertSnapshot(
            of: group(selection: .shafii), name: "chipgroup_shafii", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressedAndDisabledStatesAtDefaultAndAX3() {
        assertSnapshot(of: states, name: "chip_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func aLongLabelStaysInsideTheChipAtAX5() {
        assertSnapshot(
            of: ChipFace(
                label: "A rather long answer that has to wrap", school: nil, isSelected: true,
                isPressed: false, isEnabled: true
            ).padding(20),
            name: "chip_long_label", sizes: [.ax5]
        )
    }

    @Test func aLongLabelInAGroupWrapsInsideItsChipAtAX5On375Points() {
        let options: [ChipGroup<School>.Option] = [
            .init(id: .hanafi, label: FlowLayoutWrappingTests.longLabel, school: .hanafi),
            .init(id: .maliki, label: "Maliki", school: .maliki),
        ]
        assertSnapshot(
            of: ChipGroup(
                options: options, selection: .hanafi, accessibilityLabel: "School of law", onSelect: { _ in }
            )
            .padding(20),
            name: "chipgroup_long_label", sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    @Test func aGroupInsideADisabledAncestorDrawsTheDisabledState() {
        assertSnapshot(
            of: group(selection: .maliki).disabled(true), name: "chipgroup_disabled_by_ancestor",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func choosingAChipReportsItsId() {
        var chosen: [School] = []
        let group = ChipGroup(
            options: Self.options, selection: .unsure, accessibilityLabel: "School of law",
            onSelect: { chosen.append($0) }
        )
        group.select(Self.options[1])
        group.select(Self.options[0])
        #expect(chosen == [.maliki, .hanafi])
    }

    @Test func choosingTheSelectedChipAgainStillSelectsIt() {
        var chosen: [School] = []
        let group = ChipGroup(
            options: Self.options, selection: .maliki, accessibilityLabel: "School of law",
            onSelect: { chosen.append($0) }
        )
        group.select(Self.options[1])
        #expect(chosen == [.maliki])
    }

    @Test func onlyTheOptionMatchingTheSelectionIsSelected() {
        let group = ChipGroup(options: Self.options, selection: .shafii, accessibilityLabel: "x", onSelect: { _ in })
        #expect(Self.options.map { group.isSelected($0) } == [false, false, true, false, false])
        let none = ChipGroup(options: Self.options, selection: nil, accessibilityLabel: "x", onSelect: { _ in })
        #expect(Self.options.allSatisfy { !none.isSelected($0) })
    }

    @Test func aChipRunsItsActionWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        Chip(label: "Hanafi", isSelected: false, action: { taps += 1 }).trigger(environmentEnabled: true)
        #expect(taps == 1)
        Chip(label: "Hanafi", isSelected: false, isEnabled: false, action: { taps += 1 })
            .trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    // An ancestor's `.disabled(true)` reaches the chip as `isEnabled == false` in its environment; the action the
    // button calls checks it, so the action does not run wherever the chip is hosted.
    @Test func aChipDoesNotFireItsActionWhenAnAncestorIsDisabled() {
        var taps = 0
        let chip = Chip(label: "Hanafi", isSelected: false, action: { taps += 1 })
        chip.trigger(environmentEnabled: false)
        #expect(taps == 0)
        // Positive control: the same chip fires when nothing disables it.
        chip.trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    // The drawn state of a real chip follows `.disabled` alone: it matches the face drawn disabled.
    @Test func aDisabledChipDrawsLikeTheDisabledFaceWhetherTheFlagOrAnAncestorDisablesIt() throws {
        let disabledFace = ChipFace(label: "Hanafi", school: nil, isSelected: true, isPressed: false, isEnabled: false)
        let face = try #require(RenderedPixels(of: disabledFace))
        let byFlag = try #require(
            RenderedPixels(of: Chip(label: "Hanafi", isSelected: true, isEnabled: false, action: {}))
        )
        let byAncestor = try #require(
            RenderedPixels(of: Chip(label: "Hanafi", isSelected: true, action: {}).disabled(true))
        )
        let enabled = try #require(RenderedPixels(of: Chip(label: "Hanafi", isSelected: true, action: {})))
        #expect(byFlag.differingShare(from: face) == 0)
        #expect(byAncestor.differingShare(from: face) == 0)
        #expect(enabled.differingShare(from: face) > 0.001, "positive control")
    }

    // Accessibility

    @Test func theSelectedChipCarriesTheSelectedTrait() {
        #expect(ChoiceControl.traits(isSelected: true).contains(.isSelected))
        #expect(ChoiceControl.traits(isSelected: true).contains(.isButton))
        #expect(!ChoiceControl.traits(isSelected: false).contains(.isSelected))
        #expect(ChoiceControl.traits(isSelected: false).contains(.isButton))
    }

    @Test func theGroupAnnouncesEachChipsPosition() {
        #expect(ChipGroup<School>.positionText(index: 0, count: 5) == "1 of 5")
        #expect(ChipGroup<School>.positionText(index: 4, count: 5) == "5 of 5")
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyChipIsAtLeast44PointsInBothDirections(size: SnapshotTextSize) {
        for label in ["A", "Hanafi", "Not sure yet"] {
            let fitted = fittedSize(of: Chip(label: label, isSelected: false, action: {}), textSize: size)
            #expect(fitted.width >= 44, "\(label) at \(size): width \(fitted.width)")
            #expect(fitted.height >= 44, "\(label) at \(size): height \(fitted.height)")
        }
    }

    // Design

    @Test func selectedFillIsTheSchoolColourOrGreenWithWhiteText() {
        #expect(ChipPalette.fill(school: .hanafi, isSelected: true, isEnabled: true) == UsoolColor.School.hanafi.solid)
        #expect(ChipPalette.fill(school: .maliki, isSelected: true, isEnabled: true) == UsoolColor.School.maliki.solid)
        #expect(ChipPalette.fill(school: nil, isSelected: true, isEnabled: true) == UsoolColor.Green.s700)
        #expect(ChipPalette.fill(school: .hanafi, isSelected: false, isEnabled: true) == UsoolColor.Surface.card)
        #expect(ChipPalette.foreground(isSelected: true, isEnabled: true) == UsoolColor.Text.onDark)
        #expect(ChipPalette.foreground(isSelected: false, isEnabled: true) == UsoolColor.Text.primary)
    }

    @Test func everyStateMeetsTextContrast() {
        for school in TagSchool.allCases.map({ Optional($0) }) + [nil] {
            for selected in [true, false] {
                for enabled in [true, false] {
                    let ratio = Contrast.ratio(
                        ChipPalette.foreground(isSelected: selected, isEnabled: enabled),
                        ChipPalette.fill(school: school, isSelected: selected, isEnabled: enabled)
                    )
                    let state = "\(String(describing: school)) selected \(selected) enabled \(enabled)"
                    #expect(ratio >= 4.5, "\(state): \(ratio)")
                }
            }
        }
    }

    // A disabled chip is grey whether or not it is selected, so the selected one keeps a darker outline.
    @Test func aDisabledSelectedChipStaysDistinguishableFromADisabledOne() {
        let selected = ChipPalette.border(school: nil, isSelected: true, isEnabled: false)
        let unselected = ChipPalette.border(school: nil, isSelected: false, isEnabled: false)
        #expect(selected == UsoolColor.Text.muted)
        #expect(unselected == UsoolColor.Border.default)
    }

    @Test func pressedDimsTo082OnlyWhenEnabled() {
        #expect(UsoolPressFade.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(UsoolPressFade.opacity(isPressed: false, isEnabled: true) == 1)
        #expect(UsoolPressFade.opacity(isPressed: true, isEnabled: false) == 1)
    }
}
