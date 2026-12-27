import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

/// ADR 025, clarification of 17 Dec 2026: text in a component the prototype does not draw (marked NEW in docs/11)
/// follows rule B by its kind. Multi-line prose (a body, message, explanation or privacy line) takes the table's line
/// height, as framed prose does; one-line labels, buttons, titles and counts keep the font's own line.
///
/// Method: the height of three lines of "A" minus the height of two, hosted at 402 pt. Both are one block of text, so
/// the difference is exactly one line pitch, whatever else the component draws (an icon, a title, buttons).
@MainActor
@Suite("NEW components, multi-line prose line height")
struct NewComponentProseLineHeightTests {
    private typealias Samples = PreviewSamples
    private static let tolerance: CGFloat = 0.5
    private static let natural: CGFloat = 1.26

    private static func height(_ view: some View) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(rootView: view.frame(width: 402, alignment: .leading))
        return host.sizeThatFits(in: CGSize(width: 402, height: 10_000)).height
    }

    /// The distance between two baselines of the text the component builds from `make`.
    private static func pitch<Content: View>(_ make: (String) -> Content) -> CGFloat {
        height(make("A\nA\nA")) - height(make("A\nA"))
    }

    private func check(_ style: UsoolFont.Style, _ measured: CGFloat, _ what: String) {
        let table = UsoolFont.lineHeightPoints(style)
        let natural = style.size * Self.natural
        #expect(abs(measured - table) <= Self.tolerance, "\(what): pitch \(measured) pt, the table's is \(table)")
        // Control: the font's own line is far enough from the table's for the check to tell them apart.
        #expect(abs(table - natural) > 2 * Self.tolerance, "\(what): table \(table) pt, natural \(natural) pt")
        #expect(abs(measured - natural) > Self.tolerance, "\(what): pitch \(measured) pt is the natural line")
    }

    @Test func theEmptyStateBodyIsAtTheTablesPitch() {
        check(
            .bodyS,
            Self.pitch { EmptyStateLayout(systemImage: "location", title: "T", message: $0) { EmptyView() } },
            "EmptyState body"
        )
    }

    @Test func thePermissionPromptMessageIsAtTheTablesPitch() {
        check(
            .bodyS,
            Self.pitch { PermissionPromptLayout(kind: .location, title: "T", message: $0) { EmptyView() } },
            "PermissionPrompt message"
        )
    }

    @Test func theErrorInlineMessageIsAtTheTablesPitch() {
        check(
            .bodyS, Self.pitch { ErrorInlineLayout(title: nil, message: $0) { EmptyView() } },
            "ErrorInline message"
        )
        // The title is a one-line label and keeps the font's own line.
        let titled = Self.pitch { ErrorInlineLayout(title: $0, message: "A") { EmptyView() } }
        let natural = UsoolFont.Style.bodyS.size * Self.natural
        #expect(abs(titled - natural) <= Self.tolerance, "ErrorInline title pitch \(titled) pt, natural \(natural)")
    }

    @Test func theToastMessageIsAtTheTablesPitch() {
        check(.bodyS, Self.pitch { ToastLayout(variant: .info, message: $0) { EmptyView() } }, "Toast message")
    }

    @Test func theMentorCardMessageIsAtTheTablesPitch() {
        check(
            .captionS, Self.pitch { MentorCardLayout(title: "T", message: $0) { EmptyView() } }, "MentorCard message"
        )
        // The title is a label and keeps the font's own line.
        let titled = Self.pitch { MentorCardLayout(title: $0, message: "A") { EmptyView() } }
        let natural = UsoolFont.Style.headline.size * Self.natural
        #expect(abs(titled - natural) <= Self.tolerance, "MentorCard title pitch \(titled) pt, natural \(natural)")
    }

    @Test func theOfflineBannerMessageIsAtTheTablesPitch() {
        check(.bodyS, Self.pitch { OfflineBanner(message: Samples.resource($0)) }, "OfflineBanner message")
    }

    private func report(message: String, note: String) -> some View {
        ReportIssueLayout(
            lessonTitle: "L",
            copy: ReportIssueSheet.Copy(
                title: Samples.resource("T"), message: Samples.resource(message),
                fieldLabel: Samples.resource("F"), privacyNote: Samples.resource(note),
                sendTitle: Samples.resource("S"), cancelTitle: Samples.resource("C")
            ),
            field: { EmptyView() }, actions: { EmptyView() }
        )
    }

    @Test func theReportIssueExplanationAndPrivacyLineAreAtTheTablesPitch() {
        check(.bodyS, Self.pitch { report(message: $0, note: "A") }, "ReportIssueSheet explanation")
        check(.captionS, Self.pitch { report(message: "A", note: $0) }, "ReportIssueSheet privacy line")
    }
}
