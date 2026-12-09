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
