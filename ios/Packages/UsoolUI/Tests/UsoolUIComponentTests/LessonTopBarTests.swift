import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("LessonTopBar")
struct LessonTopBarTests {
    private func bar(position: Int, count: Int) -> LessonTopBar {
        LessonTopBar(position: position, count: count, onBack: {})
    }

    @Test func lessonThreeOfFourAtDefaultAndAX3() {
        assertSnapshot(of: bar(position: 3, count: 4).padding(22), name: "lessontopbar_3_of_4")
    }

    @Test func firstAndLastPositionsAtDefault() {
        let both = VStack(spacing: 16) {
            bar(position: 1, count: 8)
            bar(position: 8, count: 8)
        }
        .padding(22)
        assertSnapshot(of: both, name: "lessontopbar_ends", sizes: [.standard])
    }

    @Test func longPathAtAX5OnTheSmallPhone() {
        assertSnapshot(
            of: bar(position: 12, count: 14).padding(22),
            name: "lessontopbar_long", sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    @Test("G1-42 position text comes from the data: lesson 3 of 4 reads 3 / 4, not the prototype's 2 / 4")
    func positionComesFromData() {
        #expect(bar(position: 3, count: 4).positionText == "3 / 4")
        #expect(bar(position: 1, count: 8).positionText == "1 / 8")
        #expect(bar(position: 3, count: 4).filledSegments == 3)
    }

    @Test func positionIsClampedIntoTheRange() {
        #expect(bar(position: 9, count: 4).filledSegments == 4)
        #expect(bar(position: -1, count: 4).filledSegments == 0)
    }

    @Test func spokenPositionIsAFullSentence() {
        #expect(bar(position: 3, count: 4).spokenPosition == "Lesson 3 of 4")
    }

    @Test func backButtonRunsItsClosure() {
        var went = false
        LessonTopBar(position: 1, count: 4, onBack: { went = true }).back()
        #expect(went)
    }
}
