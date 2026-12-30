import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// `WordFit.wordsThatBreak` reads a rendered view, so it is only worth anything if it sees a break when there is one.
@MainActor
@Suite("WordFit")
struct WordFitTests {
    private func label(_ text: String, width: CGFloat) -> some View {
        UsoolText(verbatim: text, style: .bodyS).frame(width: width, alignment: .leading)
    }

    @Test func positiveControlAWordWiderThanItsBoxIsReportedBroken() {
        let broken = WordFit.wordsThatBreak(in: "understanding", textSize: .ax5) { label($0, width: 120) }
        #expect(broken == ["understanding"])
    }

    @Test func aWordThatFitsIsNotReported() {
        let broken = WordFit.wordsThatBreak(in: "Send", textSize: .standard) { label($0, width: 300) }
        #expect(broken.isEmpty)
    }
}
