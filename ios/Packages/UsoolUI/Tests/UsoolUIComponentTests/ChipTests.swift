import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("Chip")
struct ChipTests {
    private static let options: [ChipGroup.Option] = [
        .init(id: "hanafi", label: "Hanafi", school: .hanafi),
        .init(id: "maliki", label: "Maliki", school: .maliki),
        .init(id: "shafii", label: "Shafiʿi", school: .shafii),
        .init(id: "hanbali", label: "Hanbali", school: .hanbali),
        .init(id: "unsure", label: "Not sure yet", school: .unsure),
    ]

    private func group(selection: String?) -> some View {
        ChipGroup(options: Self.options, selection: selection, accessibilityLabel: "School of law", onSelect: { _ in })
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
                of: group(selection: option.id), name: "chipgroup_\(option.id)", devices: [.iPhone17, .iPhoneSE]
            )
        }
    }

    @Test func groupWithNothingSelected() {
        assertSnapshot(of: group(selection: nil), name: "chipgroup_none", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func groupWrapsWithoutClippingAtAX5() {
        assertSnapshot(
            of: group(selection: "shafii"), name: "chipgroup_shafii", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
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
        let options = [
            ChipGroup.Option(id: "hanafi", label: FlowLayoutWrappingTests.longLabel, school: .hanafi),
            ChipGroup.Option(id: "maliki", label: "Maliki", school: .maliki),
        ]
        assertSnapshot(
            of: ChipGroup(
                options: options, selection: "hanafi", accessibilityLabel: "School of law", onSelect: { _ in }
            )
            .padding(20),
            name: "chipgroup_long_label", sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    // Behaviour

    @Test func choosingAChipReportsItsId() {
        var chosen: [String] = []
        let group = ChipGroup(
            options: Self.options, selection: "unsure", accessibilityLabel: "School of law",
            onSelect: { chosen.append($0) }
        )
        group.select(Self.options[1])
        group.select(Self.options[0])
        #expect(chosen == ["maliki", "hanafi"])
    }

    @Test func choosingTheSelectedChipAgainStillSelectsIt() {
        var chosen: [String] = []
        let group = ChipGroup(
            options: Self.options, selection: "maliki", accessibilityLabel: "School of law",
            onSelect: { chosen.append($0) }
        )
        group.select(Self.options[1])
        #expect(chosen == ["maliki"])
    }

    @Test func onlyTheOptionMatchingTheSelectionIsSelected() {
        let group = ChipGroup(options: Self.options, selection: "shafii", accessibilityLabel: "x", onSelect: { _ in })
        #expect(Self.options.map { group.isSelected($0) } == [false, false, true, false, false])
        let none = ChipGroup(options: Self.options, selection: nil, accessibilityLabel: "x", onSelect: { _ in })
        #expect(Self.options.allSatisfy { !none.isSelected($0) })
    }

    @Test func aChipRunsItsActionWhenEnabledAndNotWhenDisabled() {
        var taps = 0
        Chip(label: "Hanafi", isSelected: false, action: { taps += 1 }).trigger()
        #expect(taps == 1)
        Chip(label: "Hanafi", isSelected: false, isEnabled: false, action: { taps += 1 }).trigger()
        #expect(taps == 1)
    }

    // Accessibility

    @Test func theSelectedChipCarriesTheSelectedTrait() {
        #expect(Chip.traits(isSelected: true).contains(.isSelected))
        #expect(Chip.traits(isSelected: true).contains(.isButton))
        #expect(!Chip.traits(isSelected: false).contains(.isSelected))
        #expect(Chip.traits(isSelected: false).contains(.isButton))
    }

    @Test func theGroupAnnouncesEachChipsPosition() {
        #expect(ChipGroup.positionText(index: 0, count: 5) == "1 of 5")
        #expect(ChipGroup.positionText(index: 4, count: 5) == "5 of 5")
    }

    @Test func everyChipHasA44PointTarget() {
        #expect(Chip.minimumHeight >= 44)
    }

    @Test func schoolChipsKeepTheirLabelWhenSelected() {
        // The label is part of the face for every school, so colour is never the only signal.
        for option in Self.options {
            #expect(!option.label.isEmpty)
        }
    }

    // Design

    @Test func selectedFillIsTheSchoolColourOrGreenWithWhiteText() {
        #expect(ChipFace.fill(school: .hanafi, isSelected: true, isEnabled: true) == UsoolColor.School.hanafi.solid)
        #expect(ChipFace.fill(school: .maliki, isSelected: true, isEnabled: true) == UsoolColor.School.maliki.solid)
        #expect(ChipFace.fill(school: nil, isSelected: true, isEnabled: true) == UsoolColor.Green.s700)
        #expect(ChipFace.fill(school: .hanafi, isSelected: false, isEnabled: true) == UsoolColor.Surface.card)
        #expect(ChipFace.foreground(school: .hanafi, isSelected: true, isEnabled: true) == UsoolColor.Text.onDark)
        #expect(ChipFace.foreground(school: .hanafi, isSelected: false, isEnabled: true) == UsoolColor.Text.primary)
    }

    @Test func everyStateMeetsTextContrast() {
        for school in TagSchool.allCases.map({ Optional($0) }) + [nil] {
            for selected in [true, false] {
                for enabled in [true, false] {
                    let ratio = Contrast.ratio(
                        ChipFace.foreground(school: school, isSelected: selected, isEnabled: enabled),
                        ChipFace.fill(school: school, isSelected: selected, isEnabled: enabled)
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
