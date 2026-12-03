import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ImamCard")
struct ImamCardTests {
    private func card(_ school: TagSchool = .hanafi) -> ImamCard {
        ImamCard(
            school: school, arabicName: PreviewSamples.imamArabic, name: PreviewSamples.imamName,
            dates: PreviewSamples.imamDates, text: PreviewSamples.imamText
        )
    }

    @Test func hanafiAtDefaultAndAX3() {
        assertSnapshot(of: card().padding(20), name: "imam_hanafi")
    }

    @Test func everySchoolColour() {
        let all = VStack(spacing: 12) {
            card(.hanafi)
            card(.maliki)
            card(.shafii)
            card(.hanbali)
        }
        .padding(20)
        assertSnapshot(of: all, name: "imam_schools", sizes: [.standard])
    }

    @Test func longContentWrapsAtAX5() {
        assertSnapshot(of: card().padding(20), name: "imam_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    @Test("G1-43 the text splits into the summary and the regions line, in order")
    func paragraphsSplitOnNewlines() {
        let view = ImamCard(
            school: .maliki, arabicName: "ar", name: "n", dates: "d", text: "First.\n**Followed today in** Place."
        )
        #expect(view.paragraphs == ["First.", "**Followed today in** Place."])
        #expect(card().paragraphs.count == 2)
    }

    @Test func blankLinesAreDropped() {
        let view = ImamCard(school: .maliki, arabicName: "ar", name: "n", dates: "d", text: "One.\n\nTwo.\n")
        #expect(view.paragraphs == ["One.", "Two."])
    }

    @Test("A11Y-3 the school is named in text and the Arabic is in the Arabic voice")
    func speaksTheSchoolByName() {
        #expect(card(.maliki).schoolName == "Maliki")
        #expect(ArabicText.speechLanguage == "ar")
    }
}
