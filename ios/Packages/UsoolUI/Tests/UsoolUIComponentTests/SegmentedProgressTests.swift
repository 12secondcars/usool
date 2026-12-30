import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SegmentedProgress")
struct SegmentedProgressTests {
    private var gallery: some View {
        VStack(alignment: .leading, spacing: 14) {
            SegmentedProgress(count: 3, current: 0)
            SegmentedProgress(count: 3, current: 1)
            SegmentedProgress(count: 3, current: 2)
            SegmentedProgress(count: 3, current: 3)
            SegmentedProgress(count: 7, current: 4)
        }
        .padding(20)
    }

    @Test func everyStateAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: gallery, name: "segmentedprogress_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: gallery, name: "segmentedprogress_states", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test func earlierSegmentsAreDoneTheCurrentOneIsCurrentTheRestAreTodo() {
        #expect(SegmentedProgress.states(count: 3, current: 1) == [.done, .current, .todo])
        #expect(SegmentedProgress.states(count: 3, current: 0) == [.current, .todo, .todo])
        #expect(SegmentedProgress.states(count: 3, current: 2) == [.done, .done, .current])
    }

    @Test func pastTheLastSegmentEverySegmentIsDone() {
        #expect(SegmentedProgress.states(count: 3, current: 3) == [.done, .done, .done])
        #expect(SegmentedProgress.states(count: 3, current: 9) == [.done, .done, .done])
    }

    @Test func outOfRangeInputsAreClamped() {
        #expect(SegmentedProgress.states(count: 3, current: -4) == [.current, .todo, .todo])
        #expect(SegmentedProgress.states(count: 0, current: 0).isEmpty)
        #expect(SegmentedProgress.states(count: -2, current: 0).isEmpty)
    }

    @Test func colourFollowsTheState() {
        #expect(SegmentedProgress.State.done.fill == UsoolColor.Brand.green)
        #expect(SegmentedProgress.State.current.fill == UsoolColor.Brand.gold)
        #expect(SegmentedProgress.State.todo.fill == UsoolColor.Border.default)
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theBarIsFivePointsTallAndFillsTheWidthAtEveryTextSize(size: SnapshotTextSize) {
        let fitted = fittedSize(of: SegmentedProgress(count: 3, current: 1), width: 300, textSize: size)
        #expect(fitted.height == 5)
        #expect(fitted.width == 300)
    }

    // Colour is never the only signal: the position is also spoken.
    @Test func theValueIsSpokenInWords() {
        let locale = SnapshotSettings.locale
        #expect(SegmentedProgress.spokenValue(count: 3, current: 1, locale: locale) == "Question 2 of 3")
        #expect(SegmentedProgress.spokenValue(count: 3, current: 0, locale: locale) == "Question 1 of 3")
        #expect(SegmentedProgress.spokenValue(count: 3, current: 3, locale: locale) == "All 3 questions answered")
    }

    @Test func theCompletedValueReadsNaturallyForOneAndForMany() {
        let locale = SnapshotSettings.locale
        #expect(SegmentedProgress.spokenValue(count: 1, current: 1, locale: locale) == "1 question answered")
        #expect(SegmentedProgress.spokenValue(count: 2, current: 2, locale: locale) == "All 2 questions answered")
        #expect(SegmentedProgress.spokenValue(count: 3, current: 3, locale: locale) == "All 3 questions answered")
    }

    @Test func aBarWithNoSegmentsSpeaksNoValue() {
        #expect(SegmentedProgress.spokenValue(count: 0, current: 0, locale: SnapshotSettings.locale).isEmpty)
    }

    // A bar with no segments has nothing to say, so VoiceOver skips it; one with segments is a single element.
    @Test func aBarWithNoSegmentsIsHiddenFromVoiceOver() {
        #expect(SegmentedProgress(count: 0, current: 0).isHiddenFromVoiceOver)
        #expect(SegmentedProgress(count: -3, current: 0).isHiddenFromVoiceOver)
        #expect(!SegmentedProgress(count: 1, current: 0).isHiddenFromVoiceOver)
        #expect(!SegmentedProgress(count: 3, current: 3).isHiddenFromVoiceOver)
    }

    @Test func aBarWithNoSegmentsDrawsNothingAndTakesNoHeight() {
        let fitted = fittedSize(of: SegmentedProgress(count: 0, current: 0), width: 300)
        #expect(fitted.height == 0)
    }
}
