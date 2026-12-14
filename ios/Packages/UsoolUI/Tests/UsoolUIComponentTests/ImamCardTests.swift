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

    /// G2-37. The imam tags in Schools.dc.html (lines 45, 52, 59, 66) are `padding: 5px 10px; border-radius: 9px`,
    /// so the drawn tag is its text plus 20 pt, read from the pixels of the rendered card.
    @Test func theSchoolTagHasTenPointsOnEachSideOfItsText() throws {
        let probe = try #require(PixelProbe(card().padding(20)))
        let fill = PixelProbe.RGB(UsoolColor.School.hanafi.fill)
        // The Arabic name on the same row antialiases through the fill colour, so look only at the tag's end of the row.
        let all = probe.points(near: fill, tolerance: 2)
        let minX = try #require(all.map(\.x).min())
        UsoolFonts.register()
        let label = UIHostingController(
            rootView: UsoolText(verbatim: card().schoolName, style: .micro, color: UsoolColor.Text.muted).fixedSize()
        )
        let textWidth = label.sizeThatFits(in: CGSize(width: 1000, height: 1000)).width
        let tag = all.filter { $0.x < minX + textWidth + 40 }
        let maxX = try #require(tag.map(\.x).max())
        let drawn = maxX - minX
        #expect(abs(drawn - (textWidth + 20)) <= 1, "tag drew \(drawn) pt wide, text is \(textWidth) pt")
    }
}
