import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("SchoolFooter")
struct SchoolFooterTests {
    @Test func standardFooterAtDefaultAndAX3() {
        assertSnapshot(of: SchoolFooter(PreviewSamples.schoolFooter).padding(20), name: "schoolfooter_standard")
    }

    @Test func standardFooterAtAX5OnTheSmallPhone() {
        assertSnapshot(
            of: SchoolFooter(PreviewSamples.schoolFooter).padding(20),
            name: "schoolfooter_standard", sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    /// G3-14: on the page itself (Schools compared) the note is a white box with a border, not a canvas inset.
    @Test func onThePageAtDefaultAndAX5() {
        let footer = SchoolFooter(PreviewSamples.schoolFooter, placement: .page).padding(20)
            .background(UsoolColor.Surface.canvas)
        assertSnapshot(of: footer, name: "schoolfooter_page", sizes: [.standard, .ax5])
    }

    @Test func markdownEmphasisIsRenderedNotShown() {
        let spoken = String(SchoolFooter.attributed(PreviewSamples.schoolFooter).characters)
        #expect(!spoken.contains("*"))
        #expect(spoken.contains("Being Muslim"))
    }

    @Test func textIsExactlyWhatTheContentSupplied() {
        let spoken = String(SchoolFooter.attributed("Plain text.").characters)
        #expect(spoken == "Plain text.")
    }
}
