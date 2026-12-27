import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SettingsList")
struct SettingsListTests {
    private typealias Sample = SettingsSample

    /// The list with the static stand-in for the switch, as the snapshots draw it.
    private func staticList(_ sections: [SettingsSection] = SettingsList.sampleSections) -> some View {
        SettingsList(sections: sections)
            .environment(\.settingsStaticSwitch, true)
            .padding(UsoolSpace.scale[10])
    }

    private func liveList(_ sections: [SettingsSection] = SettingsList.sampleSections) -> some View {
        SettingsList(sections: sections).padding(UsoolSpace.scale[10])
    }

    private func row(_ kind: SettingsRow.Kind, title: String = "A setting", enabled: Bool = true) -> SettingsRow {
        SettingsRow(id: title, title: title, kind: kind, isEnabled: enabled)
    }

    private func section(_ rows: [SettingsRow], header: String? = nil, footer: String? = nil) -> SettingsSection {
        SettingsSection(id: "s", header: header, footer: footer, rows: rows)
    }

    // Snapshots

    private func sections(_ ids: [String]) -> [SettingsSection] {
        SettingsList.sampleSections.filter { ids.contains($0.id) }
    }

    private static let partsAtAX3 = [["prayer", "learning", "usage"], ["lock", "data"], ["about"]]
    private static let partsAtAX5 = [["prayer", "learning"], ["usage"], ["lock"], ["data", "about"]]

    @Test func everyKindAtDefaultOnBothWidths() {
        assertSnapshot(of: staticList(), name: "settingslist_all", sizes: [.standard], devices: [.iPhone17, .iPhoneSE])
    }

    // From AX3 the whole list is taller than an image can be (the renderer leaves a band at the top and bottom of a
    // very tall image, and the background-coverage check reports it), so it is drawn in parts. With the settings
    // footers on the table's line height (G2-66), "lock" and "about" together left a band of 9 device pixels at the
    // top and 8 at the bottom (857 pt tall), so "about" is its own part.
    @Test func everySectionAtAX3InThreeParts() {
        for (index, ids) in Self.partsAtAX3.enumerated() {
            assertSnapshot(
                of: staticList(sections(ids)), name: "settingslist_ax3_part\(index + 1)", sizes: [.ax3],
                devices: [.iPhone17, .iPhoneSE]
            )
        }
    }

    @Test func everySectionAtAX5InFourParts() {
        for (index, ids) in Self.partsAtAX5.enumerated() {
            assertSnapshot(
                of: staticList(sections(ids)), name: "settingslist_ax5_part\(index + 1)", sizes: [.ax5],
                devices: [.iPhone17, .iPhoneSE]
            )
        }
    }

    // Together the parts show every section of the sample list, once.
    @Test func thePartsHoldEverySectionOnce() {
        let ids = SettingsList.sampleSections.map(\.id)
        #expect(ids.count == 6)
        for parts in [Self.partsAtAX3, Self.partsAtAX5] {
            #expect(parts.flatMap { $0 }.sorted() == ids.sorted())
        }
    }

    private var stateRows: [SettingsRow] {
        [
            row(.toggle(isOn: true, onChange: { _ in }), title: Sample.lockNotes, enabled: false),
            row(.picker(value: Sample.asrTimeValue, action: {}), title: Sample.asrTime, enabled: false),
            row(.navigation(value: nil, action: {}), title: Sample.replayTour, enabled: false),
            row(.toggle(isOn: true, onChange: { _ in }), title: Sample.showArabic),
            row(.toggle(isOn: false, onChange: { _ in }), title: Sample.shareUsage),
        ]
    }

    @Test func switchesOnAndOffAndRowsDisabledAtDefault() {
        assertSnapshot(
            of: staticList([section(stateRows)]), name: "settingslist_states", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // At AX3 each state is its own image: a list of five rows at AX3 ends between two device pixels, and the
    // background-coverage check reports the one pixel of the last row's edge it does not cover.
    @Test func eachStateAtAX3OnBothWidths() {
        for (index, state) in stateRows.enumerated() {
            assertSnapshot(
                of: staticList([section([state])]), name: "settingslist_state\(index + 1)", sizes: [.ax3],
                devices: [.iPhone17, .iPhoneSE]
            )
        }
    }

    @Test func pressedRowsAtDefault() {
        let face = VStack(spacing: UsoolSpace.scale[8]) {
            SettingsRowFace(
                row: row(.navigation(value: Sample.schoolOfLawValue, action: {}), title: Sample.schoolOfLaw),
                isPressed: true
            )
            SettingsRowFace(row: row(.destructive(action: {}), title: Sample.resetProgress), isPressed: true)
        }
        assertSnapshot(
            of: face.padding(UsoolSpace.scale[10]), name: "settingslist_pressed", sizes: [.standard],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func theKindsThatAreButtonsRunTheirClosureOnce() {
        var taps: [String] = []
        let rows = [
            row(.picker(value: "v", action: { taps.append("picker") })),
            row(.navigation(value: nil, action: { taps.append("navigation") })),
            row(.destructive(action: { taps.append("destructive") })),
        ]
        for item in rows { item.perform(environmentEnabled: true) }
        #expect(taps == ["picker", "navigation", "destructive"])
    }

    @Test func aDisabledRowOrADisabledAncestorDoesNotRunItsClosure() {
        var taps = 0
        let live = row(.navigation(value: nil, action: { taps += 1 }))
        live.perform(environmentEnabled: false)
        row(.navigation(value: nil, action: { taps += 1 }), enabled: false).perform(environmentEnabled: true)
        #expect(taps == 0)
        // Positive control: the same row runs when nothing disables it.
        live.perform(environmentEnabled: true)
        #expect(taps == 1)
    }

    @Test func theToggleReportsTheNewValueAndKeepsNoneOfItsOwn() {
        var reported: [Bool] = []
        let binding = SettingsRow.toggleBinding(isOn: false, onChange: { reported.append($0) })
        binding.wrappedValue = true
        // The binding reads the caller's value, not the one just written.
        #expect(binding.wrappedValue == false)
        #expect(reported == [true])
        let turnedOn = SettingsRow.toggleBinding(isOn: true, onChange: { reported.append($0) })
        turnedOn.wrappedValue = false
        #expect(reported == [true, false])
    }

}

// The rest of the suite (the type is too long for one body).
extension SettingsListTests {
    // Accessibility, read from the elements the hosted view attaches. One element per row, a header per section.

    private func nodes(_ sections: [SettingsSection]) -> [AccessibilityNode] {
        accessibilityNodes(of: liveList(sections), width: 375)
    }

    @Test func eachRowIsOneElementWithItsTitleAndValue() throws {
        let rows = [
            row(.picker(value: Sample.asrTimeValue, action: {}), title: Sample.asrTime),
            row(.navigation(value: Sample.schoolOfLawValue, action: {}), title: Sample.schoolOfLaw),
            row(.navigation(value: nil, action: {}), title: Sample.replayTour),
            row(.destructive(action: {}), title: Sample.resetProgress),
            row(.value(Sample.versionValue), title: Sample.versionTitle),
        ]
        let found = nodes([section(rows)])
        #expect(found.count == rows.count, "\(found)")
        #expect(found.map(\.label) == rows.map(\.title))
        #expect(found[0].value == Sample.asrTimeValue)
        #expect(found[1].value == Sample.schoolOfLawValue)
        #expect(found[2].value == nil || found[2].value == "")
        #expect(found[4].value == Sample.versionValue)
        let buttons = found.map { $0.traits.contains(.button) }
        #expect(buttons == [true, true, true, true, false], "the value row is not a button: \(buttons)")
    }

    @Test func aToggleIsASwitchWithItsTitleAndItsState() throws {
        let switchOff = row(.toggle(isOn: false, onChange: { _ in }), title: "T")
        let switchOn = row(.toggle(isOn: true, onChange: { _ in }), title: "T")
        let off = try #require(nodes([section([switchOff])]).first)
        let onNode = try #require(nodes([section([switchOn])]).first)
        #expect(off.label == "T")
        #expect(off.traits.contains(.toggleButton), "traits \(off.traits)")
        #expect(onNode.traits.contains(.toggleButton))
        #expect(off.value != onNode.value, "off \(off.value ?? "nil"), on \(onNode.value ?? "nil")")
    }

    @Test func aSectionHeaderIsAHeadingAndAFooterIsPlainText() throws {
        let rows = [row(.navigation(value: nil, action: {}), title: "Row")]
        let found = nodes([section(rows, header: Sample.sectionPrivacy, footer: Sample.shareUsageFooter)])
        let header = try #require(found.first { $0.label == Sample.sectionPrivacy })
        let footer = try #require(found.first { $0.label == Sample.shareUsageFooter })
        #expect(header.traits.contains(.header))
        #expect(!footer.traits.contains(.header) && !footer.traits.contains(.button))
        // Positive control: a row is not a heading.
        #expect(try #require(found.first { $0.label == "Row" }).traits.contains(.header) == false)
        // A section with no header speaks no heading.
        let bare = nodes([section(rows)])
        // `allSatisfy` passes on an empty tree: the row is there first.
        #expect(bare.count == rows.count, "\(bare)")
        #expect(bare.allSatisfy { !$0.traits.contains(.header) })
    }

    @Test func aDisabledRowIsNotEnabledForVoiceOverAndAnEnabledOneIs() throws {
        let enabled = try #require(nodes([section([row(.navigation(value: nil, action: {}))])]).first)
        let disabled = try #require(
            nodes([section([row(.navigation(value: nil, action: {}), enabled: false)])]).first
        )
        #expect(!enabled.traits.contains(.notEnabled))
        #expect(disabled.traits.contains(.notEnabled))
    }

    @Test func theResetRowIsSaidInWordsAndNotInRed() throws {
        let found = try #require(nodes([section([row(.destructive(action: {}), title: Sample.resetProgress)])]).first)
        #expect(found.label == Sample.resetProgress)
        let list = staticList([section([row(.destructive(action: {}), title: Sample.resetProgress)])])
        let pixels = try #require(PixelProbe(list))
        let rect = CGRect(x: 0, y: 0, width: pixels.pointSize.width, height: pixels.pointSize.height)
        let red = PixelProbe.RGB(UsoolColor.Feedback.wrongBorder)
        // Red-orange is reserved for a wrong quiz answer (03 §1), so the row is not drawn in it.
        #expect(pixels.nearest(to: red, in: rect).distance(to: red) > 30)
        // Positive control: the search does find that colour when it is drawn.
        let swatch = Rectangle().fill(UsoolColor.Feedback.wrongBorder).frame(height: 20)
        let control = try #require(PixelProbe(swatch))
        let controlRect = CGRect(x: 0, y: 0, width: control.pointSize.width, height: control.pointSize.height)
        #expect(control.nearest(to: red, in: controlRect).distance(to: red) <= 2)
    }

    // Size and layout

    private var everyKind: [SettingsRow] {
        [
            row(.toggle(isOn: true, onChange: { _ in }), title: Sample.showArabic),
            row(.picker(value: Sample.asrTimeValue, action: {}), title: Sample.asrTime),
            row(.navigation(value: Sample.schoolOfLawValue, action: {}), title: Sample.schoolOfLaw),
            row(.navigation(value: nil, action: {}), title: Sample.replayTour),
            row(.destructive(action: {}), title: Sample.resetProgress),
            row(.value(Sample.versionValue), title: Sample.versionTitle),
        ]
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyRowIsAtLeast44PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        for item in everyKind {
            let single = SettingsList(sections: [section([item])]).environment(\.settingsStaticSwitch, true)
            let fitted = fittedSize(of: single, width: 375, textSize: size)
            #expect(fitted.height >= 44, "\(item.title) at \(size): \(fitted)")
            #expect(fitted.width == 375, "\(item.title) at \(size): \(fitted)")
        }
    }

    // One target per row: nothing sits beside the row's own button that could be tapped by mistake.
    @Test func everyRowIsTheOnlyTargetInItsLineSoNoTwoTargetsAreCloserThanEightPoints() throws {
        let found = nodes([section(everyKind)])
        let targets = found.filter { $0.traits.contains(.button) || $0.traits.contains(.toggleButton) }
        #expect(targets.count == everyKind.count - 1, "five targets for six rows (the value row has none): \(found)")
    }

    // The static stand-in has the height of the real switch row at every size (as TextArea's stand-in does).
    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theStandInSwitchRowIsAsTallAsTheRealOne(size: SnapshotTextSize) {
        let toggle = section([row(.toggle(isOn: true, onChange: { _ in }), title: Sample.lockNotes)])
        for width in [CGFloat(375), 402] {
            let real = fittedSize(of: SettingsList(sections: [toggle]), width: width, textSize: size)
            let standIn = fittedSize(
                of: SettingsList(sections: [toggle]).environment(\.settingsStaticSwitch, true),
                width: width, textSize: size
            )
            #expect(abs(real.height - standIn.height) < 1, "\(size) at \(width): real \(real), stand-in \(standIn)")
        }
    }

    // Every word of every approved title and value stays whole at AX5 on the narrowest phone, in every row kind.
    @Test func noWordBreaksAtAX5On375() {
        let titles = [
            Sample.asrTime, Sample.schoolOfLaw, Sample.showArabic, Sample.replayTour, Sample.shareUsage,
            Sample.lockNotes, Sample.exportData, Sample.resetProgress, Sample.whyUsool, Sample.shareUsool,
        ]
        let kinds: [(String) -> SettingsRow.Kind] = [
            { _ in .toggle(isOn: true, onChange: { _ in }) }, { .picker(value: $0, action: {}) },
            { .navigation(value: $0, action: {}) }, { _ in .destructive(action: {}) }, { .value($0) },
        ]
        for title in titles {
            for word in title.split(separator: " ").map(String.init) {
                for kind in kinds {
                    let view = staticList([section([row(kind(word), title: word)])])
                    let cramped = fittedSize(of: view, width: 375, textSize: .ax5).height
                    let roomy = fittedSize(of: view, width: 4000, textSize: .ax5).height
                    #expect(abs(cramped - roomy) < 0.5, "\"\(word)\": \(cramped) vs \(roomy)")
                }
            }
        }
    }

    // Positive control for the measurement above.
    @Test func theWordMeasurementSeesAWordThatBreaks() {
        let tooLong = String(repeating: "W", count: 40)
        let view = staticList([section([row(.navigation(value: nil, action: {}), title: tooLong)])])
        #expect(
            fittedSize(of: view, width: 375, textSize: .ax5).height
                > fittedSize(of: view, width: 4000, textSize: .ax5).height + 1
        )
    }

    // One layout decision for the whole list: rows that carry a value put it beside the title until the text is
    // large and under it from then on, all alike (the picker, the navigation row and the value row).
    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyRowWithAValueIsLaidOutTheSameWay(size: SnapshotTextSize) throws {
        let kinds: [SettingsRow.Kind] = [
            .picker(value: "Value", action: {}), .navigation(value: "Value", action: {}), .value("Value"),
        ]
        var bands: Set<Int> = []
        for kind in kinds {
            let list = staticList([section([row(kind, title: "Title")])])
            let pixels = try #require(PixelProbe(list, textSize: size))
            bands.insert(pixels.inkBands(against: .init(UsoolColor.Surface.canvas)).count)
        }
        #expect(bands.count == 1, "\(size): value rows differ in layout, band counts \(bands)")
    }

    // Design, read from what is drawn: a white card with the default border around the rows.
    @Test func theRowsSitInAWhiteCardWithTheDefaultBorder() throws {
        let list = staticList([section([row(.navigation(value: nil, action: {}), title: "Row")])])
        let pixels = try #require(PixelProbe(list))
        let inside = pixels.color(x: UsoolSpace.scale[10] + 100, y: UsoolSpace.scale[10] + 3)
        #expect(inside.distance(to: .init(UsoolColor.Surface.card)) <= 2, "\(inside)")
        let edge = pixels.color(x: UsoolSpace.scale[10] + 0.5, y: UsoolSpace.scale[10] + 20)
        #expect(edge.distance(to: .init(UsoolColor.Border.default)) <= 2, "\(edge)")
    }

    @Test func theSwitchStandInIsGreenWhenOnAndNotWhenOff() throws {
        func hasGreen(_ isOn: Bool) throws -> Bool {
            let list = staticList([section([row(.toggle(isOn: isOn, onChange: { _ in }), title: "T")])])
            let pixels = try #require(PixelProbe(list))
            let rect = CGRect(x: 0, y: 0, width: pixels.pointSize.width, height: pixels.pointSize.height)
            let green = PixelProbe.RGB(UsoolColor.Green.s700)
            return pixels.nearest(to: green, in: rect).distance(to: green) <= 2
        }
        #expect(try hasGreen(true))
        #expect(try !hasGreen(false))
    }

    // The sample copy is approved text; the catalog holds no Settings words of its own.
    @Test func theUsoolUICatalogHoldsNoSettingsCopy() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        for text in [Sample.resetProgress, Sample.shareUsage, Sample.lockNotes, Sample.schoolOfLaw] {
            #expect(!CatalogReader.contains(text, in: catalog), "\(text)")
        }
        // Positive control.
        #expect(CatalogReader.contains("Progress", in: catalog))
    }
}
