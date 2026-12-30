import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SchoolFilter")
struct SchoolFilterTests {
    private static let labels = SchoolFilter.Labels(
        all: SchoolFilterSample.all, hanafi: SchoolFilterSample.hanafi, maliki: SchoolFilterSample.maliki,
        shafii: SchoolFilterSample.shafii, hanbali: SchoolFilterSample.hanbali
    )

    private func filter(
        _ selection: SchoolFilterChoice, isEnabled: Bool = true,
        onSelect: @escaping (SchoolFilterChoice) -> Void = { _ in }
    ) -> SchoolFilter {
        SchoolFilter(
            labels: Self.labels, selection: selection, accessibilityLabel: SchoolFilterSample.groupLabel,
            isEnabled: isEnabled, onSelect: onSelect
        )
    }

    private func page(_ filter: some View) -> some View { filter.padding(UsoolSpace.scale[10]) }

    // Snapshots

    @Test(arguments: SchoolFilterChoice.allCases)
    func everySelectionAtDefaultAndAX3OnBothWidths(choice: SchoolFilterChoice) {
        assertSnapshot(
            of: page(filter(choice)), name: "schoolfilter_\(choice.rawValue)", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func holdsAtAX5() {
        assertSnapshot(
            of: page(filter(.shafii)), name: "schoolfilter_shafii", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func disabledAtDefaultAndAX3() {
        assertSnapshot(
            of: page(filter(.maliki, isEnabled: false)), name: "schoolfilter_disabled",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func choosingAChipReportsItsChoice() {
        var chosen: [SchoolFilterChoice] = []
        let live = filter(.all, onSelect: { chosen.append($0) })
        for choice in SchoolFilterChoice.allCases { live.select(choice) }
        #expect(chosen == [.all, .hanafi, .maliki, .shafii, .hanbali])
    }

    @Test func theSelectionIsAnInputAndTheFilterKeepsNone() {
        var chosen: [SchoolFilterChoice] = []
        let live = filter(.hanafi, onSelect: { chosen.append($0) })
        live.select(.hanbali)
        // Choosing does not move the selection: only the caller does, by passing a new one in.
        #expect(live.selection == .hanafi)
        #expect(chosen == [.hanbali])
    }

    // Accessibility, read from the elements the hosted view attaches.

    private func chips(_ view: some View) -> [AccessibilityNode] {
        accessibilityNodes(of: view).filter { $0.traits.contains(.button) }
    }

    @Test func fiveChipsInOrderEachWithItsPositionAndTheirTextAlwaysShown() throws {
        let nodes = chips(filter(.maliki))
        #expect(nodes.map(\.label) == [
            SchoolFilterSample.all, SchoolFilterSample.hanafi, SchoolFilterSample.maliki,
            SchoolFilterSample.shafii, SchoolFilterSample.hanbali,
        ])
        let count = SchoolFilterChoice.allCases.count
        #expect(nodes.count == count)
        #expect(nodes.map(\.value) == (1...count).map { "\($0) of \(count)" })
    }

    @Test func exactlyTheSelectedChipCarriesTheSelectedTrait() throws {
        for (index, choice) in SchoolFilterChoice.allCases.enumerated() {
            let selected = chips(filter(choice)).map { $0.traits.contains(.selected) }
            #expect(selected.filter { $0 }.count == 1, "\(choice): \(selected)")
            #expect(selected[index], "\(choice) selects chip \(index): \(selected)")
        }
    }

    @Test func aDisabledFilterIsNotEnabledForVoiceOverAndAnEnabledOneIs() {
        // Each read must find every chip: `allSatisfy` passes on an empty tree, so the count is checked first.
        let count = SchoolFilterChoice.allCases.count
        let enabled = chips(filter(.all))
        #expect(enabled.count == count)
        #expect(enabled.allSatisfy { !$0.traits.contains(.notEnabled) })
        let byFlag = chips(filter(.all, isEnabled: false))
        #expect(byFlag.count == count)
        #expect(byFlag.allSatisfy { $0.traits.contains(.notEnabled) })
        let byAncestor = chips(filter(.all).disabled(true))
        #expect(byAncestor.count == count)
        #expect(byAncestor.allSatisfy { $0.traits.contains(.notEnabled) })
    }

    // The five names are inputs; the preview samples take them from the catalog, so the ʿ is the catalog's own.
    @Test func theShafiiLabelUsesTheCatalogsOwnModifierLetter() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        let catalogKey = try #require(CatalogReader.value(for: "Shafiʿi", in: catalog))
        #expect(SchoolFilterSample.shafii.unicodeScalars.map(\.value) == catalogKey.unicodeScalars.map(\.value))
        #expect(SchoolFilterSample.shafii.unicodeScalars.contains { $0.value == 0x02BF })
        // Positive control: the straight apostrophe is a different scalar and would not match.
        #expect("Shafi'i".unicodeScalars.map(\.value) != catalogKey.unicodeScalars.map(\.value))
    }

    // Size and layout

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyChipIsAtLeast44PointsTall(size: SnapshotTextSize) {
        for label in [Self.labels.all, Self.labels.hanafi, Self.labels.shafii, Self.labels.hanbali] {
            let chip = Chip(label: label, isSelected: false, action: {})
            #expect(fittedSize(of: chip, width: 375, textSize: size).height >= 44, "\(label) at \(size)")
        }
        #expect(fittedSize(of: filter(.all), width: 375, textSize: size).height >= 44)
    }

    // No label breaks mid-word at AX5 on the narrowest phone. The filter gives each chip the whole row (the screen's
    // width less its 20 pt margins): a chip as tall there as with all the room it could want has not wrapped.
    private func chipHeight(_ label: String, width: CGFloat) -> CGFloat {
        fittedSize(of: Chip(label: label, isSelected: true, action: {}), width: width, textSize: .ax5).height
    }

    @Test func noLabelBreaksAtAX5On375() {
        let row = 375 - 2 * UsoolSpace.scale[10]
        let all = [Self.labels.all, Self.labels.hanafi, Self.labels.maliki, Self.labels.shafii, Self.labels.hanbali]
        for label in all {
            #expect(abs(chipHeight(label, width: row) - chipHeight(label, width: 4000)) < 0.5, "\"\(label)\"")
        }
        // The filter itself, at that size, is no wider than the screen.
        let whole = fittedSize(of: page(filter(.shafii)), width: 375, textSize: .ax5)
        #expect(whole.width <= 375, "\(whole)")
    }

    // Positive control for the measurement: a label too long for a line does grow the chip.
    @Test func theMeasurementSeesALabelThatBreaks() {
        let tooLong = String(repeating: "W", count: 40)
        let row = 375 - 2 * UsoolSpace.scale[10]
        #expect(chipHeight(tooLong, width: row) > chipHeight(tooLong, width: 4000) + 1)
    }

    // Design, read from what is drawn: the selected chip is filled with its school's colour.
    @Test func theSelectedChipIsFilledWithItsSchoolsColour() throws {
        func hasColour(_ choice: SchoolFilterChoice, _ colour: Color) throws -> Bool {
            let pixels = try #require(PixelProbe(page(filter(choice))))
            let rect = CGRect(x: 0, y: 0, width: pixels.pointSize.width, height: pixels.pointSize.height)
            return pixels.nearest(to: .init(colour), in: rect).distance(to: .init(colour)) <= 2
        }
        #expect(try hasColour(.hanafi, UsoolColor.School.hanafi.solid))
        #expect(try hasColour(.shafii, UsoolColor.School.shafii.solid))
        #expect(try hasColour(.maliki, UsoolColor.School.maliki.solid))
        // Positive controls: the colour is not there when another chip is selected.
        #expect(try !hasColour(.maliki, UsoolColor.School.hanafi.solid))
        #expect(try !hasColour(.hanafi, UsoolColor.School.shafii.solid))
    }

    @Test func allIsGreenAndTheOtherFourAreTheirSchoolsColours() {
        #expect(SchoolFilterChoice.all.school == nil)
        #expect(SchoolFilterChoice.hanafi.school == .hanafi)
        #expect(SchoolFilterChoice.maliki.school == .maliki)
        #expect(SchoolFilterChoice.shafii.school == .shafii)
        #expect(SchoolFilterChoice.hanbali.school == .hanbali)
    }
}
