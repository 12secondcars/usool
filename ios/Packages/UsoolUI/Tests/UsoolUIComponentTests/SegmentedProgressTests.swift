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

    @Test func segmentsAreFivePointsTall() {
        #expect(SegmentedProgress.segmentHeight == 5)
    }

    // Colour is never the only signal: the position is also spoken.
    @Test func theValueIsSpokenInWords() {
        #expect(SegmentedProgress(count: 3, current: 1).accessibilityText == "Question 2 of 3")
        #expect(SegmentedProgress(count: 3, current: 0).accessibilityText == "Question 1 of 3")
        #expect(SegmentedProgress(count: 3, current: 3).accessibilityText == "All 3 questions answered")
    }
}
