import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

enum SegmentedFilterTestPick: Hashable, CaseIterable, Sendable {
    case all, essentials, third
}

@MainActor
@Suite("SegmentedFilter")
struct SegmentedFilterTests {
    typealias Pick = SegmentedFilterTestPick

    typealias Filter = SegmentedFilter<Pick>

    private static let labels: [Pick: String] = [
        .all: SegmentedFilterSample.allLessons,
        .essentials: SegmentedFilterSample.essentialsFirst,
        .third: SegmentedFilterSample.third,
    ]

    private static func options(_ picks: [Pick]) -> [Filter.Option] {
        picks.map { .init(id: $0, label: labels[$0] ?? "") }
    }

    nonisolated static let two: [Pick] = [.all, .essentials]
    nonisolated static let three: [Pick] = [.all, .essentials, .third]

    private func filter(
        _ selection: Pick, of picks: [Pick] = SegmentedFilterTests.two, isEnabled: Bool = true,
        onSelect: @escaping (Pick) -> Void = { _ in }
    ) -> Filter {
        Filter(
            options: Self.options(picks), selection: selection, accessibilityLabel: SegmentedFilterSample.groupLabel,
            isEnabled: isEnabled, onSelect: onSelect
        )
    }

    /// The frame's own numbers (Path.dc.html:30-38), literal so that a token expression cannot agree with itself.
    static let frameTrackHeight: CGFloat = 52
    static let frameTrackPadding: CGFloat = 4

    /// The screen's 20 pt margins around the control, as the Path draws it.
    private func page(_ filter: some View) -> some View { filter.padding(.horizontal, UsoolSpace.scale[10]) }

    private static func repoRoot(_ filePath: String = #filePath) -> URL {
        var url = URL(fileURLWithPath: filePath)
        for _ in 0..<6 { url.deleteLastPathComponent() }
        return url
    }

    private static func read(_ path: String) throws -> String {
        try String(contentsOf: repoRoot().appendingPathComponent(path), encoding: .utf8)
    }

    // Snapshots: default and AX3 on both widths for each state, AX5 on both widths for each state.

    @Test(arguments: SegmentedFilterTests.two)
    func twoSegmentsEverySelectionAtDefaultAndAX3OnBothWidths(pick: Pick) {
        assertSnapshot(
            of: page(filter(pick)), name: "segmentedfilter_two_\(pick)", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test(arguments: SegmentedFilterTests.three)
    func threeSegmentsEverySelectionAtDefaultAndAX3OnBothWidths(pick: Pick) {
        assertSnapshot(
            of: page(filter(pick, of: Self.three)), name: "segmentedfilter_three_\(pick)",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func disabledAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(
            of: page(filter(.essentials, isEnabled: false)), name: "segmentedfilter_disabled",
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test(arguments: SegmentedFilterTests.two)
    func twoSegmentsHoldAtAX5OnBothWidths(pick: Pick) {
        assertSnapshot(
            of: page(filter(pick)), name: "segmentedfilter_two_\(pick)", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test(arguments: SegmentedFilterTests.three)
    func threeSegmentsHoldAtAX5OnBothWidths(pick: Pick) {
        assertSnapshot(
            of: page(filter(pick, of: Self.three)), name: "segmentedfilter_three_\(pick)", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func disabledHoldsAtAX5OnBothWidths() {
        assertSnapshot(
            of: page(filter(.essentials, isEnabled: false)), name: "segmentedfilter_disabled", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func tappingEachSegmentReportsThatSegmentsOption() {
        // Activated through the hosted accessibility elements, as VoiceOver's double tap does, so the button's own
        // action is what runs. The selection stays `.all` throughout: a tap reports its own segment, not the chosen one.
        let chosen = Reported<[Pick]>([])
        AutomationFlag.whileEnabled {
            let (window, controller) = hostedController(
                filter(.all, of: Self.three, onSelect: { chosen.value.append($0) }), width: 375
            )
            defer { window?.isHidden = true }
            controller.view.layoutIfNeeded()
            for pick in Self.three {
                let accepted = activateAccessibilityElement(labelled: Self.labels[pick] ?? "", in: controller.view)
                #expect(accepted, "\(pick) was not found or did not accept the activation")
            }
            // Control: a segment that is not there is reported, not silently accepted.
            #expect(!activateAccessibilityElement(labelled: "no such segment", in: controller.view))
        }
        #expect(chosen.value == [.all, .essentials, .third])
    }

    // Accessibility, read from the elements the hosted view attaches.

    private func segments(_ view: some View, width: CGFloat = 375, size: SnapshotTextSize = .standard)
        -> [AccessibilityNode] {
        accessibilityNodes(of: view, width: width, textSize: size).filter { $0.traits.contains(.button) }
    }

    @Test func eachSegmentIsAButtonWithItsLabelAndItsPlaceInTheGroup() {
        let nodes = segments(filter(.essentials, of: Self.three))
        #expect(nodes.map(\.label) == [
            SegmentedFilterSample.allLessons, SegmentedFilterSample.essentialsFirst, SegmentedFilterSample.third,
        ])
        #expect(nodes.map(\.value) == ["1 of 3", "2 of 3", "3 of 3"])
        let pair = segments(filter(.all))
        #expect(pair.map(\.value) == ["1 of 2", "2 of 2"])
    }

    @Test func exactlyTheSelectedSegmentCarriesTheSelectedTrait() {
        for (index, pick) in Self.three.enumerated() {
            let selected = segments(filter(pick, of: Self.three)).map { $0.traits.contains(.selected) }
            #expect(selected.count == Self.three.count)
            #expect(selected.filter { $0 }.count == 1, "\(pick): \(selected)")
            #expect(selected[index], "\(pick) selects segment \(index): \(selected)")
        }
    }

    @Test func theGroupHasItsLabelAndHoldsItsSegments() {
        // A container is not an element, so the hosted tree does not list it: read what the view applies.
        let probe = ViewProbe(filter(.all))
        #expect(probe.attachments.contains { $0.label == SegmentedFilterSample.groupLabel })
        #expect(probe.attachments.contains { $0.behavior != nil })
        // Positive control: the same filter given another group label shows that label to the probe, and not this one.
        let other = ViewProbe(
            Filter(
                options: Self.options(Self.two), selection: .all, accessibilityLabel: "A different group",
                onSelect: { _ in }
            )
        )
        #expect(other.attachments.contains { $0.label == "A different group" })
        #expect(!other.attachments.contains { $0.label == SegmentedFilterSample.groupLabel })
        // The segments are separate elements under it, and none of them carries the group's label.
        let nodes = segments(filter(.all))
        #expect(nodes.count == 2)
        #expect(!nodes.contains { $0.label == SegmentedFilterSample.groupLabel })
    }

    @Test func aDisabledFilterIsNotEnabledForVoiceOverAndAnEnabledOneIs() {
        // Each read must find every segment: `allSatisfy` passes on an empty tree, so the count is checked first.
        let enabled = segments(filter(.all))
        #expect(enabled.count == 2)
        #expect(enabled.allSatisfy { !$0.traits.contains(.notEnabled) })
        let byFlag = segments(filter(.all, isEnabled: false))
        #expect(byFlag.count == 2)
        #expect(byFlag.allSatisfy { $0.traits.contains(.notEnabled) })
        let byAncestor = segments(filter(.all).disabled(true))
        #expect(byAncestor.count == 2)
        #expect(byAncestor.allSatisfy { $0.traits.contains(.notEnabled) })
    }

    // Size and layout

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everySegmentIsAtLeast44PointsInBothDirectionsOn375(size: SnapshotTextSize) {
        for picks in [Self.two, Self.three] {
            let nodes = segments(page(filter(.all, of: picks)), size: size)
            #expect(nodes.count == picks.count)
            for node in nodes {
                #expect(node.frame.height >= 44, "\(node.label ?? "") at \(size): \(node.frame)")
                #expect(node.frame.width >= 44, "\(node.label ?? "") at \(size): \(node.frame)")
            }
        }
    }

    @Test func atTheDefaultSizeTheSegmentsAreEqualAndSideBySideAndTheTrackIs44PlusItsPadding() {
        let nodes = segments(filter(.all, of: Self.three), width: 402)
        #expect(nodes.count == 3)
        let widths = nodes.map(\.frame.width)
        #expect(widths.allSatisfy { abs($0 - widths[0]) < 0.5 }, "\(widths)")
        #expect(Set(nodes.map(\.frame.minY)).count == 1)
        #expect(nodes.map(\.frame.minX) == nodes.map(\.frame.minX).sorted())
        #expect(nodes.allSatisfy { abs($0.frame.height - 44) < 0.5 })
        let track = fittedSize(of: filter(.all), width: 402).height
        // The frame (Path.dc.html:30-38) draws the track 52 pt tall: 44 pt segments inside 4 pt of padding.
        #expect(abs(track - Self.frameTrackHeight) < 0.5, "\(track)")
    }

    @Test func atAccessibilitySizesTheSegmentsStackOneUnderTheOtherAtFullWidth() {
        for size in [SnapshotTextSize.ax3, .ax5] {
            let nodes = segments(page(filter(.all, of: Self.three)), size: size)
            #expect(nodes.count == 3)
            #expect(Set(nodes.map(\.frame.minX)).count == 1, "\(size): \(nodes.map(\.frame))")
            #expect(Set(nodes.map(\.frame.width)).count == 1, "\(size): \(nodes.map(\.frame))")
            #expect(nodes.map(\.frame.minY) == nodes.map(\.frame.minY).sorted())
            #expect(Set(nodes.map(\.frame.minY)).count == 3)
            // Each is as wide as the row (375 less two 20 pt margins less the track's own padding).
            #expect(abs(nodes[0].frame.width - (375 - 2 * UsoolSpace.scale[10] - 2 * Self.frameTrackPadding)) < 0.5)
        }
    }

    @Test func theStackingSwitchIsAtTheFirstAccessibilitySize() {
        for size in DynamicTypeSize.allCases {
            #expect(Filter.stacks(for: size) == size.isAccessibilitySize, "\(size)")
        }
        #expect(Filter.stacks(for: .accessibility1))
        #expect(!Filter.stacks(for: .xxxLarge))
    }

    // No label breaks mid-word at AX5 on the narrowest phone.
    @Test func noLabelBreaksAtAX5On375() {
        for label in Self.labels.values {
            let broken = WordFit.wordsThatBreak(in: label, width: 375, textSize: .ax5) { word in
                page(
                    Filter(
                        options: [.init(id: Pick.all, label: word), .init(id: Pick.essentials, label: "x")],
                        selection: .all, accessibilityLabel: SegmentedFilterSample.groupLabel, onSelect: { _ in }
                    )
                )
            }
            #expect(broken.isEmpty, "\"\(label)\": \(broken)")
        }
    }

    // Positive control for the measurement: a word too long for the line does break.
    @Test func theMeasurementSeesAWordThatBreaks() {
        let tooLong = String(repeating: "W", count: 40)
        let broken = WordFit.wordsThatBreak(in: tooLong, width: 375, textSize: .ax5) { word in
            page(
                Filter(
                    options: [.init(id: Pick.all, label: word), .init(id: Pick.essentials, label: "x")],
                    selection: .all, accessibilityLabel: SegmentedFilterSample.groupLabel, onSelect: { _ in }
                )
            )
        }
        #expect(broken == [tooLong])
    }

}

// Design, the words and the catalog keys.
extension SegmentedFilterTests {
    // Design, read from what is drawn: the selected segment is white with green 700 text, in its own rectangle.
    private struct Drawn {
        let rect: CGRect
        let white: Bool
        let green: Bool
        let track: Bool
    }

    /// Segment `index` of `count`, as the picture holds it: the track fills the picture's width, 4 pt of padding around
    /// and between the segments, and each segment is 44 pt tall.
    private func segmentRect(_ index: Int, of count: Int, in pixels: PixelProbe) -> CGRect {
        let pad = Self.frameTrackPadding
        let width = (pixels.pointSize.width - 2 * pad - CGFloat(count - 1) * pad) / CGFloat(count)
        return CGRect(x: pad + CGFloat(index) * (width + pad), y: pad, width: width, height: 44)
    }

    private func drawn(_ pick: Pick, segment index: Int) throws -> Drawn {
        let pixels = try #require(PixelProbe(filter(pick)))
        #expect(abs(pixels.pointSize.height - Self.frameTrackHeight) < 0.5, "\(pixels.pointSize)")
        let rect = segmentRect(index, of: 2, in: pixels).insetBy(dx: 2, dy: 2)
        let white = PixelProbe.RGB(UsoolColor.Surface.card)
        let green = PixelProbe.RGB(UsoolColor.Green.s700)
        let track = PixelProbe.RGB(UsoolColor.track)
        return Drawn(
            rect: rect,
            white: pixels.nearest(to: white, in: rect).distance(to: white) <= 2,
            green: pixels.nearest(to: green, in: rect).distance(to: green) <= 2,
            track: pixels.nearest(to: track, in: rect).distance(to: track) <= 2
        )
    }

    @Test func theSelectedSegmentDrawsWhiteWithGreenTextInItsOwnRectangle() throws {
        for (index, pick) in Self.two.enumerated() {
            let selected = try drawn(pick, segment: index)
            #expect(selected.white, "\(pick) fill")
            #expect(selected.green, "\(pick) text")
        }
    }

    @Test func theUnselectedSegmentDrawsTheTrackWithNeitherWhiteNorGreen() throws {
        // Controls: the same rectangles with the other segment chosen hold the track, no white and no green.
        for (index, pick) in Self.two.enumerated() {
            let other = try drawn(pick, segment: 1 - index)
            #expect(!other.white, "\(pick): the other segment has no white")
            #expect(!other.green, "\(pick): the other segment has no green text")
            #expect(other.track, "\(pick): the other segment is the track")
        }
    }

    @Test func theSelectedSegmentAlsoDiffersInWeightNotOnlyInColour() {
        // The drawn label: bold when chosen is wider than semibold when not, for the same words.
        let words = SegmentedFilterSample.essentialsFirst
        let selected = fittedSize(of: SegmentLabel(label: words, isSelected: true).fixedSize()).width
        let unselected = fittedSize(of: SegmentLabel(label: words, isSelected: false).fixedSize()).width
        #expect(selected > unselected, "\(selected) vs \(unselected)")
    }

    // The words: the frame's own, byte for byte.
    @Test func theLabelsAndGroupLabelAreTheFramesOwnWords() throws {
        let frame = try Self.read("prototype/Path.dc.html")
        let segments = try #require(
            frame.firstMatch(of: /filters: \[\{ id: 'all', label: '([^']+)' \}, \{ id: 'ess', label: '([^']+)' \}\]/)
        ).output
        let group = try #require(frame.firstMatch(of: /role="group" aria-label="([^"]+)"/)).output.1
        #expect(Array(SegmentedFilterSample.allLessons.utf8) == Array(String(segments.1).utf8))
        #expect(Array(SegmentedFilterSample.essentialsFirst.utf8) == Array(String(segments.2).utf8))
        #expect(Array(SegmentedFilterSample.groupLabel.utf8) == Array(String(group).utf8))
        // Positive control: a hand-typed stand-in is not the frame's words.
        #expect(Array("All".utf8) != Array(String(segments.1).utf8))
        let generated = try Self.read(
            "ios/Packages/UsoolUI/Sources/UsoolUI/Previews/SegmentedFilterG2PreviewSamples.swift"
        )
        #expect(generated.contains("/// frame text, no key: the first segment"))
        #expect(generated.contains("/// frame text, no key: the second segment"))
        #expect(generated.contains("/// frame text, no key: the group's aria-label"))
    }

    @Test func theThirdLabelIsTheUsoolUICatalogsEssentialKey() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        let value = try #require(CatalogReader.value(for: "Essential", in: catalog))
        #expect(Array(SegmentedFilterSample.third.utf8) == Array(value.utf8))
    }

    // The position text is a key the UsoolUI catalog already holds, in the same pattern as the chips.
    @Test func thePositionTextUsesTheCatalogsExistingKey() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(CatalogReader.contains("%lld of %lld", in: catalog))
    }
}
