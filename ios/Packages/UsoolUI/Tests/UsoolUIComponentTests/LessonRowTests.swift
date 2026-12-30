import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("LessonRow")
struct LessonRowTests {
    private static let stage = PathSample.stage3
    private static let locale = SnapshotSettings.locale
    /// A title that is plainly not content: tests that need some text and no particular lesson use this one.
    private static let dummyTitle = "Placeholder title"
    /// Where the third lesson of the stage sits, in words ("Lesson 3 of n"), with n from the content pack.
    private static let thirdOfStage = "Lesson 3 of \(stage.lessonCount)"

    private func face(
        _ index: Int, state: LessonRow.State, tag: Bool = false, pressed: Bool = false
    ) -> LessonRowFace {
        LessonRowFace(
            title: Self.stage.lessons[index].title, state: state,
            essentialLabel: tag ? PathSample.essentialLabel : nil, isPressed: pressed
        )
    }

    private func row(
        _ index: Int = 2, state: LessonRow.State = .current, tag: Bool = true, action: @escaping () -> Void = {}
    ) -> LessonRow {
        LessonRow(
            title: Self.stage.lessons[index].title, position: index + 1, of: Self.stage.lessonCount, state: state,
            essentialLabel: tag ? PathSample.essentialLabel : nil, action: action
        )
    }

    /// The six looks of one list: each state with and without the Essential tag.
    private var states: some View {
        VStack(spacing: 0) {
            face(0, state: .done)
            face(1, state: .done, tag: true)
            face(2, state: .current)
            face(2, state: .current, tag: true)
            face(3, state: .notStarted)
            face(3, state: .notStarted, tag: true)
        }
        .padding(UsoolSpace.scale[8])
    }

    private var longest: some View {
        LessonRowFace(
            title: PathSample.longestLessonTitle, state: .notStarted, essentialLabel: PathSample.essentialLabel,
            isPressed: false
        )
        .padding(UsoolSpace.scale[8])
    }

    // Snapshots

    @Test func everyStateWithAndWithoutTheTagAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "lessonrow_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: states, name: "lessonrow_states", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theLongestRealTitleAtDefaultAX3AndAX5OnBothWidths() {
        assertSnapshot(
            of: longest, name: "lessonrow_longest", sizes: [.standard, .ax3, .ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressedAtDefaultAndAX3() {
        assertSnapshot(
            of: VStack(spacing: 0) {
                face(1, state: .done, tag: true, pressed: true)
                face(2, state: .current, pressed: true)
                face(3, state: .notStarted, pressed: true)
            }.padding(UsoolSpace.scale[8]),
            name: "lessonrow_pressed", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func disabledAtDefaultAndAX3() {
        assertSnapshot(
            of: VStack(spacing: 0) {
                face(1, state: .done, tag: true)
                face(2, state: .current)
                face(3, state: .notStarted)
            }.disabled(true).padding(UsoolSpace.scale[8]),
            name: "lessonrow_disabled", devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func tappingTheRowRunsItsActionOnce() {
        var taps = 0
        row(action: { taps += 1 }).trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    @Test func aDisabledRowDoesNotRunItsAction() {
        var taps = 0
        let live = row(action: { taps += 1 })
        live.trigger(environmentEnabled: false)
        #expect(taps == 0)
        // Positive control: the same row fires when nothing disables it.
        live.trigger(environmentEnabled: true)
        #expect(taps == 1)
    }

    // Accessibility, read from the elements the hosted view attaches.

    @Test func theRowIsOneButtonWhoseLabelHoldsTheTitleAndTheTag() throws {
        let nodes = accessibilityNodes(of: row())
        #expect(nodes.count == 1, "one element per row: \(nodes)")
        let node = try #require(nodes.first)
        #expect(node.traits.contains(.button))
        let label = try #require(node.label)
        #expect(label.contains(Self.stage.lessons[2].title))
        #expect(label.contains(PathSample.essentialLabel))
        // Positive control: a row without a tag does not speak one.
        let plain = try #require(accessibilityNodes(of: row(tag: false)).first)
        #expect(try #require(plain.label) == Self.stage.lessons[2].title)
    }

    @Test func theStateAndThePositionAreSpokenInWordsAndTheThreeStatesDiffer() throws {
        var values: [String] = []
        for state in LessonRow.State.allCases {
            let node = try #require(accessibilityNodes(of: row(state: state)).first)
            let value = try #require(node.value)
            values.append(value)
            #expect(value.contains(Self.thirdOfStage), "\(state): \(value)")
        }
        #expect(Set(values).count == 3, "each state has its own words: \(values)")
        #expect(values[0].hasPrefix("Completed"))
        #expect(values[1].hasPrefix("Current lesson"))
        #expect(values[2].hasPrefix("Not started"))
    }

    @Test func aDisabledRowIsNotEnabledForVoiceOverAndAnEnabledOneIs() throws {
        let enabled = try #require(accessibilityNodes(of: row()).first)
        #expect(!enabled.traits.contains(.notEnabled))
        let disabled = try #require(accessibilityNodes(of: row().disabled(true)).first)
        #expect(disabled.traits.contains(.notEnabled))
    }

    @Test func anEmptyTagLabelDrawsAndSpeaksNoTag() throws {
        let empty = LessonRow(
            title: Self.stage.lessons[2].title, position: 3, of: Self.stage.lessonCount, state: .current,
            essentialLabel: "", action: {}
        )
        let node = try #require(accessibilityNodes(of: empty).first)
        #expect(node.label == Self.stage.lessons[2].title)
    }

    @Test func theStateWordsAndThePositionWordsHaveKeyStyleCatalogKeysWithDefaults() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(CatalogReader.value(for: "LessonRow.state.done", in: catalog) == "Completed")
        #expect(CatalogReader.value(for: "LessonRow.state.current", in: catalog) == "Current lesson")
        #expect(CatalogReader.value(for: "LessonRow.state.notStarted", in: catalog) == "Not started")
        #expect(CatalogReader.value(for: "LessonRow.position", in: catalog) == "Lesson %1$lld of %2$lld")
    }

    // A failed lookup speaks the default words, never the key.
    @Test func aFailedLookupStillSpeaksTheWordsAndNotTheKey() {
        let empty = Bundle(for: BundleToken.self)
        for state in LessonRow.State.allCases {
            let spoken = LessonRow.spokenState(state, locale: Self.locale, bundle: empty)
            #expect(!spoken.contains("LessonRow"), "\(state): \(spoken)")
            #expect(spoken == LessonRow.spokenState(state, locale: Self.locale, bundle: .module))
        }
        let spoken = LessonRow.spokenPosition(3, of: Self.stage.lessonCount, locale: Self.locale, bundle: empty)
        #expect(spoken == Self.thirdOfStage)
    }

    // Size and layout

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theRowIsAtLeast44PointsTallAndFillsTheWidth(size: SnapshotTextSize) {
        for state in LessonRow.State.allCases {
            let fitted = fittedSize(of: face(0, state: state), width: 375, textSize: size)
            #expect(fitted.height >= 44, "\(state) at \(size): \(fitted)")
            #expect(fitted.width == 375, "\(state) at \(size): \(fitted)")
        }
    }

    // The frame's row is 60 pt tall: `min-height: 48px` on a content-box row with 6 pt above and below (measured in
    // Chrome). Exactly 60 on one line at the default size, not "at least 44".
    @Test func aOneLineRowIsExactlySixtyPointsTallAtTheDefaultSize() {
        #expect(LessonRow.minimumHeight == 60)
        for state in LessonRow.State.allCases {
            for tag in [false, true] {
                let height = fittedSize(of: face(0, state: state, tag: tag), width: 375).height
                #expect(height == 60, "\(state), tag \(tag): \(height)")
            }
        }
        // Positive control: a longer title at a large size is taller than 60.
        #expect(fittedSize(of: longest, width: 375, textSize: .ax5).height > 60)
    }

    // The longest real title wraps at spaces, never inside a word and never off the edge, at AX5 on the narrowest
    // phone. A word that fits on one line is as tall in the real row as in a row with all the room it could want.
    @Test func noWordInTheLongestTitleBreaksAtAX5On375() {
        for word in PathSample.longestLessonTitle.split(separator: " ").map(String.init) {
            let cramped = fittedSize(of: wordRow(word), width: 375, textSize: .ax5)
            let roomy = fittedSize(of: wordRow(word), width: 4000, textSize: .ax5)
            #expect(abs(cramped.height - roomy.height) < 0.5, "\"\(word)\": \(cramped.height) vs \(roomy.height)")
        }
        let whole = fittedSize(of: longest, width: 375, textSize: .ax5)
        #expect(whole.width <= 375, "nothing runs off the edge: \(whole)")
    }

    // Positive control for the measurement above: a word that cannot fit does break, and the test sees it.
    @Test func theWordMeasurementSeesAWordThatBreaks() {
        let tooLong = String(repeating: "W", count: 40)
        let cramped = fittedSize(of: wordRow(tooLong), width: 375, textSize: .ax5)
        let roomy = fittedSize(of: wordRow(tooLong), width: 4000, textSize: .ax5)
        #expect(cramped.height > roomy.height + 1)
    }

    // The longest single word in any lesson title, the harder case than the longest title.
    @Test func noWordOfAnyLessonTitleBreaksAtAX5On375() {
        let word = PathSample.longestLessonWord
        let cramped = fittedSize(of: wordRow(word), width: 375, textSize: .ax5)
        let roomy = fittedSize(of: wordRow(word), width: 4000, textSize: .ax5)
        #expect(abs(cramped.height - roomy.height) < 0.5, "\"\(word)\": \(cramped.height) vs \(roomy.height)")
    }

    // At every text size, on both widths, the longest word of any title stays whole: the row stacks before a word
    // would break (the dimension cards broke a word from xxLarge, before the accessibility sizes).
    @Test(arguments: [
        DynamicTypeSize.xSmall, .large, .xLarge, .xxLarge, .xxxLarge, .accessibility1, .accessibility2,
        .accessibility3, .accessibility4, .accessibility5,
    ])
    func theLongestWordStaysWholeAtEveryTextSize(size: DynamicTypeSize) {
        for width in [CGFloat(375), 402] {
            let row = wordRow(PathSample.longestLessonWord).environment(\.dynamicTypeSize, size)
            let roomy = wordRow(PathSample.longestLessonWord).environment(\.dynamicTypeSize, size)
            let cramped = fittedSize(of: row, width: width).height
            let unbroken = fittedSize(of: roomy, width: 4000).height
            #expect(abs(cramped - unbroken) < 0.5, "\(size) at \(width): \(cramped) vs \(unbroken)")
        }
    }

    private func dummyFace(_ state: LessonRow.State) -> LessonRowFace {
        LessonRowFace(title: Self.dummyTitle, state: state, essentialLabel: nil, isPressed: false)
    }

    private func wordRow(_ word: String) -> some View {
        LessonRowFace(title: word, state: .notStarted, essentialLabel: PathSample.essentialLabel, isPressed: false)
            .padding(UsoolSpace.scale[8])
    }

    // One layout decision per list: with and without the tag, in every state, a row at one text size is laid out
    // the same way (one band of ink when the icon, title and tag share a line, two when they stack).
    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func everyRowOfAListIsLaidOutTheSameWay(size: SnapshotTextSize) throws {
        var bands: Set<Int> = []
        for state in LessonRow.State.allCases {
            for tag in [false, true] {
                let view = LessonRowFace(
                    title: Self.dummyTitle, state: state, essentialLabel: tag ? PathSample.essentialLabel : nil,
                    isPressed: false
                )
                let drawn = try #require(PixelProbe(view, textSize: size))
                bands.insert(drawn.inkBands(against: .init(UsoolColor.Surface.canvas)).count)
            }
        }
        #expect(bands.count == 1, "\(size): rows differ in layout, band counts \(bands)")
        // Positive control: the stacked layout does show more bands than the inline one.
        let inline = try #require(
            PixelProbe(dummyFace(.done))
        )
        let stacked = try #require(
            PixelProbe(dummyFace(.done),
                textSize: .ax5
            )
        )
        #expect(
            stacked.inkBands(against: .init(UsoolColor.Surface.canvas)).count
                > inline.inkBands(against: .init(UsoolColor.Surface.canvas)).count
        )
    }
}

/// A class whose bundle is the test bundle, which holds no `LessonRow.*` keys.
private final class BundleToken {}
