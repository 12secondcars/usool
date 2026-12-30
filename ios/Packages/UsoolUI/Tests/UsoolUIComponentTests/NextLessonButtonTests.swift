import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NextLessonButton")
struct NextLessonButtonTests {
    private var gallery: some View {
        VStack(spacing: 20) {
            NextLessonButton(.next(title: "Ghusl, the ritual bath"), onContinue: {})
            NextLessonButton(.checkIn, onContinue: {})
            NextLessonButton(.endOfPath, previousTitle: "Family, kin and neighbors", onContinue: {}, onPrevious: {})
        }
        .padding(22)
    }

    @Test func allThreeStatesAtDefaultAndAX3() {
        assertSnapshot(of: gallery, name: "nextlessonbutton_states")
    }

    @Test func longTitleWrapsWithoutClippingAtAX5() {
        let button = NextLessonButton(
            .next(title: "Trusting God when things are hard and you feel alone"),
            previousTitle: "Family, kin and neighbors", onContinue: {}
        )
        assertSnapshot(
            of: button.padding(22), name: "nextlessonbutton_long", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    /// "Check your understanding" is the real full-width primary title on the 12 lessons with a check-in
    /// (Lesson.dc.html:83). It is read from the UsoolUI catalog by its key. Its word "understanding" cannot fit a
    /// 375 pt screen at AX5, so the title is capped at AX4 (03 §8, ADR 025).
    @Test func theCheckInTitleAtAX5OnASmallScreenDrawsEveryWordWholeInsideTheButton() throws {
        let key = "Check your understanding"
        let title = try CatalogReader.english(key, in: CatalogReader.strings(at: CatalogReader.usoolUI))
        let button = NextLessonButton(.checkIn, onContinue: {})
        #expect(button.title == title)
        let check = try #require(pillCheck(button, title: title))
        #expect(check.widestWord.width <= check.labelWidth, "\(check.widestWord) in a label \(check.labelWidth) wide")
        #expect(check.outsideShape == 0, "\(check.outsideShape) label pixels outside the shape \(check.shape)")
        #expect(check.outsideFill == 0, "\(check.outsideFill) label pixels outside the drawn fill")
        #expect(
            check.drawnLines == check.wrappedLines,
            "drew \(check.drawnLines) lines, word wrap gives \(check.wrappedLines)"
        )
    }

    /// All three titles behave the same.
    @Test func everyTitleAtAX5OnASmallScreenDrawsEveryWordWholeInsideTheButton() throws {
        let destinations: [NextLessonDestination] = [
            .next(title: "Trusting God when things are hard and you feel alone"), .checkIn, .endOfPath,
        ]
        for destination in destinations {
            let button = NextLessonButton(destination, onContinue: {})
            let check = try #require(pillCheck(button, title: button.title))
            #expect(check.widestWord.width <= check.labelWidth, "\(button.title): \(check.widestWord)")
            #expect(check.outsideShape == 0, "\(button.title): \(check.outsideShape) pixels outside the shape")
            #expect(check.outsideFill == 0, "\(button.title): \(check.outsideFill) pixels outside the fill")
            #expect(
                check.drawnLines == check.wrappedLines,
                "\(button.title): drew \(check.drawnLines) lines, word wrap gives \(check.wrappedLines)"
            )
        }
    }

    private func pillCheck(_ button: NextLessonButton, title: String) -> PillLabelCheck? {
        PillLabelCheck(
            view: button.padding(22), title: title, device: .iPhoneSE, renderedAt: .ax5,
            labelSize: .accessibility4,
            fill: PixelProbe.RGB(UsoolColor.Green.s700), ink: PixelProbe.RGB(UsoolColor.Text.onDark),
            radius: UsoolButton.Variant.primary.height / 2,
            horizontalPadding: UsoolButtonChrome<EmptyView>.horizontalPadding(isAccessibilitySize: true)
        )
    }

    // MARK: The large content viewer

    /// Everything SwiftUI stores in a view value, as text. The view's own `body` is dumped, so the modifiers it applies
    /// show up as their types and stored values.
    private func dumped(_ value: some View) -> String {
        var text = ""
        dump(value, to: &text, maxDepth: 60)
        return text
    }

    /// The string of the large content view in a dumped view, or nil when the view has none.
    private func largeContentTitle(in dump: String) -> String? {
        guard let start = dump.range(of: "largeContentView:") else { return nil }
        let rest = dump[start.upperBound...]
        guard let open = rest.range(of: "verbatim: \"") else { return nil }
        let after = rest[open.upperBound...]
        guard let close = after.firstIndex(of: "\"") else { return nil }
        return String(after[..<close])
    }

    @Test func theLargeContentReaderFindsAViewerAndAMissingOne() {
        let withViewer = Text(verbatim: "Hello")
            .accessibilityShowsLargeContentViewer { Text(verbatim: "Full title here") }
        #expect(largeContentTitle(in: dumped(withViewer)) == "Full title here")
        #expect(largeContentTitle(in: dumped(Text(verbatim: "Hello"))) == nil)
    }

    /// 03 §8: the capped title is offered in full by the large content viewer, for every title.
    @Test func theButtonOffersItsFullTitleInTheLargeContentViewer() {
        let destinations: [NextLessonDestination] = [
            .next(title: "Trusting God when things are hard and you feel alone"), .checkIn, .endOfPath,
        ]
        for destination in destinations {
            let button = NextLessonButton(destination, onContinue: {})
            #expect(largeContentTitle(in: dumped(button.body)) == button.title, "\(button.title)")
        }
    }

    // MARK: The cap

    private func height(of view: some View, at size: DynamicTypeSize) -> CGFloat {
        UsoolFonts.register()
        let host = UIHostingController(
            rootView: view.frame(width: SnapshotDevice.iPhoneSE.width).environment(\.dynamicTypeSize, size)
        )
        return host.sizeThatFits(in: CGSize(width: SnapshotDevice.iPhoneSE.width, height: 10_000)).height
    }

    /// The cap starts above AX4: through AX4 the title still grows with the setting, at AX5 it stays at AX4.
    @Test func theTitleGrowsThroughAX4AndStopsThere() {
        let destinations: [NextLessonDestination] = [.next(title: "Ghusl, the ritual bath"), .checkIn, .endOfPath]
        for destination in destinations {
            let button = NextLessonButton(destination, onContinue: {}).padding(22)
            let heights = [DynamicTypeSize.accessibility2, .accessibility3, .accessibility4, .accessibility5]
                .map { height(of: button, at: $0) }
            #expect(heights[1] > heights[0], "AX3 \(heights[1]) is not taller than AX2 \(heights[0])")
            #expect(heights[2] > heights[1], "AX4 \(heights[2]) is not taller than AX3 \(heights[1])")
            #expect(abs(heights[3] - heights[2]) < 0.5, "AX5 \(heights[3]) differs from AX4 \(heights[2])")
        }
    }

    /// "Check your understanding" at AX5 on the small phone: capped at AX4, every word whole.
    @Test func checkInTitleCapsAtAX4OnTheSmallPhone() {
        assertSnapshot(
            of: NextLessonButton(.checkIn, onContinue: {}).padding(22),
            name: "nextlessonbutton_check", sizes: [.ax5], devices: [.iPhoneSE]
        )
    }

    @Test func nextStateNamesTheLesson() {
        let button = NextLessonButton(.next(title: "Ghusl, the ritual bath"), onContinue: {})
        #expect(button.title == "Next: Ghusl, the ritual bath")
    }

    @Test func checkInState() {
        #expect(NextLessonButton(.checkIn, onContinue: {}).title == "Check your understanding")
    }

    @Test func endOfPathState() {
        #expect(NextLessonButton(.endOfPath, onContinue: {}).title == "Stage complete: back to the path")
    }

    @Test func previousLinkOnlyWhenThereIsAPreviousLesson() {
        #expect(NextLessonButton(.checkIn, onContinue: {}).previousText == nil)
        let withPrevious = NextLessonButton(.checkIn, previousTitle: "Family, kin and neighbors", onContinue: {})
        #expect(withPrevious.previousText == "Previous: Family, kin and neighbors")
    }

    @Test func tappingTheButtonFiresContinueOnly() {
        var continued = 0
        var wentBack = 0
        let button = NextLessonButton(
            .checkIn, previousTitle: "Earlier", onContinue: { continued += 1 }, onPrevious: { wentBack += 1 }
        )
        button.continueTapped()
        #expect(continued == 1 && wentBack == 0)
    }

    @Test func tappingThePreviousLinkFiresPreviousOnly() {
        var continued = 0
        var wentBack = 0
        let button = NextLessonButton(
            .checkIn, previousTitle: "Earlier", onContinue: { continued += 1 }, onPrevious: { wentBack += 1 }
        )
        button.previousTapped()
        #expect(continued == 0 && wentBack == 1)
    }

    @Test func buttonIsThePrimaryPillAndTheLinkHas44Points() {
        #expect(UsoolButton.Variant.primary.height >= 44)
        #expect(InlineLinkButton.minimumHeight >= 44)
    }
}
