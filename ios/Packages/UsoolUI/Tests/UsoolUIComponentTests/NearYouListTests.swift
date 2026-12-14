import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NearYouList")
struct NearYouListTests {
    private typealias Samples = PreviewSamples

    private var jumuah: NearYouList.Row {
        NearYouList.Row(
            id: "jumuah", kind: .fridayPrayer, title: Samples.resource(Samples.circleNearYouJumuah),
            name: Samples.syntheticPartnerName, time: Samples.syntheticJumuahTime
        )
    }

    private var circle: NearYouList.Row {
        NearYouList.Row(
            id: "circle", kind: .newMuslimCircle, title: Samples.resource(Samples.circleNearYouCircle),
            name: Samples.syntheticPartnerName, time: Samples.syntheticCircleTime
        )
    }

    private var emptyState: EmptyState {
        EmptyState(
            systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
            message: Samples.resource(Samples.emptyCircleNoPartnersBody)
        )
    }

    private func list(
        rows: [NearYouList.Row]? = nil, onSelect: ((String) -> Void)? = nil, isEnabled: Bool = true
    ) -> NearYouList {
        NearYouList(
            heading: Samples.resource(Samples.circleNearYouTitle), rows: rows ?? [jumuah, circle],
            emptyState: emptyState, isEnabled: isEnabled, onSelect: onSelect
        )
    }

    // Snapshots

    @Test func jumuahAndCircleRowsAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: list().padding(20), name: "nearyoulist_rows", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5OnBothWidths() {
        assertSnapshot(
            of: list().padding(20), name: "nearyoulist_rows", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func tappableRowsShowAChevron() {
        assertSnapshot(
            of: list(onSelect: { _ in }).padding(20), name: "nearyoulist_tappable", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func pressedAndDisabledRows() {
        let view = VStack(spacing: 8) {
            NearYouRowFace(row: jumuah, isTappable: true, isPressed: true, isEnabled: true)
            NearYouRowFace(row: circle, isTappable: true, isPressed: false, isEnabled: false)
        }
        .padding(20)
        assertSnapshot(of: view, name: "nearyoulist_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func anEmptyListShowsTheEmptyState() {
        assertSnapshot(of: list(rows: []).padding(20), name: "nearyoulist_empty", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theEmptyListHoldsAtAX5OnBothWidths() {
        assertSnapshot(
            of: list(rows: []).padding(20), name: "nearyoulist_empty", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // No word breaks in the middle

    @Test func theRowTextFitsWithoutBreakingAWordAtAX5OnTheNarrowWidth() {
        let pagePadding: CGFloat = 20  // the `.padding(20)` the snapshots put around the view
        let textWidth = SnapshotDevice.iPhoneSE.width - 2 * pagePadding - 2 * NearYouMetrics.rowHorizontalPadding
            - 2 * NearYouMetrics.borderWidth
        let title = WordFit.widestWord(in: Samples.circleNearYouJumuah, style: .bodyS, weight: .bold, textSize: .ax5)
        #expect(title.width <= textWidth, "\(title.word) is \(title.width) pt in \(textWidth) pt")
        let circleTitle = WordFit.widestWord(
            in: Samples.circleNearYouCircle, style: .bodyS, weight: .bold, textSize: .ax5
        )
        #expect(circleTitle.width <= textWidth, "\(circleTitle.word) is \(circleTitle.width) pt in \(textWidth) pt")
        let detail = WordFit.widestWord(
            in: "\(Samples.syntheticPartnerName) · \(Samples.syntheticCircleTime)", style: .captionS, textSize: .ax5
        )
        #expect(detail.width <= textWidth, "\(detail.word) is \(detail.width) pt in \(textWidth) pt")
    }

    // Behaviour

    @Test func selectingARowReportsItsIDAndNothingElse() {
        var picked: [String] = []
        let view = list(onSelect: { picked.append($0) })
        view.select("circle")
        #expect(picked == ["circle"])
    }

    @Test func aDisabledListAndAStaticListReportNothing() {
        var picked: [String] = []
        list(onSelect: { picked.append($0) }, isEnabled: false).select("jumuah")
        list().select("jumuah")
        #expect(picked.isEmpty)
    }

    @Test func anEmptyListShowsTheEmptyStateInsteadOfRows() {
        #expect(list(rows: []).showsEmptyState)
        #expect(!list().showsEmptyState)
    }

    // Accessibility

    @Test func eachRowIsOneElementThatReadsTitleNameAndTime() {
        #expect(
            NearYouList.spokenText(title: "Friday prayer", name: "A", time: "1:15 PM") == "Friday prayer, A, 1:15 PM"
        )
    }

    @Test func aTappableRowIsAButtonAndAStaticRowIsNot() {
        #expect(NearYouList.rowTraits(isTappable: true).contains(.isButton))
        #expect(!NearYouList.rowTraits(isTappable: false).contains(.isButton))
        #expect(NearYouList.headingTraits.contains(.isHeader))
    }

    @Test func rowsAreAtLeast44PointsTallAndEightPointsApart() {
        #expect(NearYouMetrics.minimumRowHeight >= 44)
        #expect(NearYouMetrics.rowSpacing >= 8)
    }

    @Test func textAndIconsMeetContrastOnTheirFills() {
        #expect(Contrast.ratio(NearYouMetrics.titleColor, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(NearYouMetrics.detailColor, UsoolColor.Surface.card) >= 4.5)
        for kind in NearYouList.RowKind.allCases {
            #expect(Contrast.ratio(kind.iconColor, kind.tint) >= 3, "\(kind)")
        }
    }

    @Test func pressedDimsTo082() {
        #expect(NearYouRowStyle.opacity(isPressed: true, isEnabled: true) == 0.82)
        #expect(NearYouRowStyle.opacity(isPressed: true, isEnabled: false) == 1)
    }
}
