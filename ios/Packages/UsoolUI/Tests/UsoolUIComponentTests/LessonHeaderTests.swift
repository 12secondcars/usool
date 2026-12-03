import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("LessonHeader")
struct LessonHeaderTests {
    private var essential: LessonHeader {
        LessonHeader(
            stageNumber: 1, stageTitle: "Foundations", lessonNumber: 3, lessonCount: 4,
            title: "The three dimensions of Islam", readMinutes: 7, isEssential: true
        )
    }

    private var optional: LessonHeader {
        LessonHeader(
            stageNumber: 3, stageTitle: "Worship", lessonNumber: 1, lessonCount: 9,
            title: "Why we pray", readMinutes: 5, isEssential: false
        )
    }

    @Test func essentialLessonAtDefaultAndAX3() {
        assertSnapshot(of: essential.padding(22), name: "lessonheader_essential")
    }

    @Test func lessonWithoutEssentialAtDefault() {
        assertSnapshot(of: optional.padding(22), name: "lessonheader_plain", sizes: [.standard])
    }

    @Test func longTitleAtAX3AndAX5() {
        let header = LessonHeader(
            stageNumber: 5, stageTitle: "Living as a Muslim", lessonNumber: 12, lessonCount: 14,
            title: "Trusting God when things are hard and you feel alone",
            readMinutes: 12, isEssential: true
        )
        assertSnapshot(of: header.padding(22), name: "lessonheader_long", sizes: [.ax3, .ax5])
    }

    @Test func kickerIsBuiltFromParametersOnly() {
        #expect(essential.kicker == "Stage 1 · Foundations · Lesson 3 of 4")
        #expect(optional.kicker == "Stage 3 · Worship · Lesson 1 of 9")
    }

    @Test func metaShowsEssentialOnlyWhenTheLessonIsEssential() {
        #expect(essential.meta == "7 min read · Essential")
        #expect(optional.meta == "5 min read")
    }

    @Test func titleIsAHeading() {
        #expect(LessonHeader.titleTraits.contains(.isHeader))
    }

    @Test func nothingBelongsToTheViewExceptItsParameters() {
        let other = LessonHeader(
            stageNumber: 7, stageTitle: "Growth", lessonNumber: 2, lessonCount: 5,
            title: "Anything", readMinutes: 1, isEssential: false
        )
        #expect(other.kicker == "Stage 7 · Growth · Lesson 2 of 5")
        #expect(other.meta == "1 min read")
    }
}
