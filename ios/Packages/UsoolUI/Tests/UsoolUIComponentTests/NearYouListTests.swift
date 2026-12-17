import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("NearYouList")
struct NearYouListTests {
    private typealias Samples = PreviewSamples

    private static let jumuahTime = Samples.syntheticJumuahTime(locale: SnapshotSettings.locale)
    private static let circleTime = Samples.syntheticCircleTime(locale: SnapshotSettings.locale)

    private var jumuah: NearYouList.Row {
        NearYouList.Row(
            id: "jumuah", kind: .fridayPrayer, title: Samples.resource(Samples.circleNearYouJumuah),
            name: Samples.syntheticPartnerName, time: Self.jumuahTime
        )
    }

    private var circle: NearYouList.Row {
        NearYouList.Row(
            id: "circle", kind: .newMuslimCircle, title: Samples.resource(Samples.circleNearYouCircle),
            name: Samples.syntheticPartnerName, time: Self.circleTime
        )
    }

    /// The empty state the screen would pass. `withAction` adds a button, only so a test can show the probe sees one.
    private func emptyState(withAction: Bool = false) -> EmptyState {
        EmptyState(
            systemImage: "person.3", title: Samples.resource(Samples.emptyCircleNoPartnersTitle),
            message: Samples.resource(Samples.emptyCircleNoPartnersBody),
            action: withAction ? StateAction(title: Samples.resource("Synthetic action"), perform: {}) : nil
        )
    }

    private func list(rows: [NearYouList.Row]? = nil, emptyWithAction: Bool = false) -> NearYouList {
        NearYouList(
            heading: Samples.resource(Samples.circleNearYouTitle), rows: rows ?? [jumuah, circle],
            emptyState: emptyState(withAction: emptyWithAction)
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

    @Test func anEmptyListShowsTheEmptyState() {
        assertSnapshot(of: list(rows: []).padding(20), name: "nearyoulist_empty", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func theEmptyListHoldsAtAX5OnBothWidths() {
        assertSnapshot(
            of: list(rows: []).padding(20), name: "nearyoulist_empty", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // No word breaks in the middle: the widest word alone in its line must not make the row taller than a
    // one-letter word does, measured on the rendered view at AX5 on 375 pt.

    private func rowHeightGrowth(title: String, name: String, time: String) -> CGFloat {
        let wide = NearYouList.Row(
            id: "w", kind: .newMuslimCircle, title: Samples.resource(title), name: name, time: time
        )
        let narrow = NearYouList.Row(
            id: "n", kind: .newMuslimCircle, title: Samples.resource("x"), name: "x", time: "x"
        )
        let width = SnapshotDevice.iPhoneSE.width
        let tall = HostedSize.size(of: NearYouRow(row: wide).padding(20), width: width, textSize: .ax5).height
        let short = HostedSize.size(of: NearYouRow(row: narrow).padding(20), width: width, textSize: .ax5).height
        return tall - short
    }

    @Test func theWidestTitleWordKeepsTheRowTheHeightOfAOneLetterWordAtAX5OnTheNarrowWidth() {
        for title in [Samples.circleNearYouJumuah, Samples.circleNearYouCircle] {
            let widest = WordFit.widestWord(in: title, style: .bodyS, weight: .bold, textSize: .ax5).word
            #expect(rowHeightGrowth(title: widest, name: "x", time: "x") == 0, "\(widest)")
        }
    }

    @Test func theWidestDetailWordKeepsTheRowTheHeightOfAOneLetterWordAtAX5OnTheNarrowWidth() {
        let detail = NearYouList.detailText(name: Samples.syntheticPartnerName, time: Self.circleTime)
        let widest = WordFit.widestWord(in: detail, style: .captionS, textSize: .ax5).word
        #expect(rowHeightGrowth(title: "x", name: widest, time: "x") == 0, "\(widest)")
    }

    @Test func aWordWiderThanTheRowDoesGrowIt() {  // positive control for the two tests above
        let wide = String(repeating: "W", count: 40)
        #expect(rowHeightGrowth(title: wide, name: "x", time: "x") > 0)
    }

    // The frame's own glyphs (Circle.dc.html lines 57 and 61)

    @Test func theFridayRowDrawsTheFramesMasjidShapeAndNotASymbol() {
        let friday = ViewProbe(NearYouRowContent(row: jumuah))
        #expect(friday.typeNames.contains("UsoolUI.MasjidGlyph"))
        #expect(friday.imageCount == 0)
    }

    @Test func theCircleRowKeepsItsTwoFigureSymbolAndDrawsNoMasjid() {  // positive control for the test above
        let circleRow = ViewProbe(NearYouRowContent(row: circle))
        #expect(!circleRow.typeNames.contains("UsoolUI.MasjidGlyph"))
        #expect(circleRow.imageCount == 1)
    }

    @Test func theMasjidShapeIsTheFramesArchAndDoorOnItsTwentyFourUnitGrid() {
        let path = MasjidGlyph().path(in: CGRect(x: 0, y: 0, width: 24, height: 24))
        let bounds = path.boundingRect
        // `M4 21V11a8 8 0 0 1 16 0v10z`: the arch tops out at 11 - 8 = 3, the walls run from x 4 to 20, base at 21.
        #expect(abs(bounds.minX - 4) < 0.01 && abs(bounds.maxX - 20) < 0.01)
        #expect(abs(bounds.minY - 3) < 0.01 && abs(bounds.maxY - 21) < 0.01)
        #expect(path.contains(CGPoint(x: 12, y: 5)))
        #expect(!path.contains(CGPoint(x: 2, y: 5)))
        let doubled = MasjidGlyph().path(in: CGRect(x: 0, y: 0, width: 48, height: 48)).boundingRect
        #expect(abs(doubled.minY - 6) < 0.01 && abs(doubled.maxX - 40) < 0.01)
    }

    @Test func theMasjidStrokeHasButtCapsAndRoundJoinsAsTheFrameDraws() {
        let style = NearYouMetrics.glyphStyle(size: 24)
        #expect(style.lineCap == .butt && style.lineJoin == .round)
        #expect(abs(style.lineWidth - 1.8) < 0.001)
        // The row really draws with it (the view is read, not the metric beside it).
        let drawn = ViewProbe.values(of: StrokeStyle.self, in: NearYouRowContent(row: jumuah))
        #expect(!drawn.isEmpty, "no stroke style found in the row")
        #expect(drawn.allSatisfy { $0.lineCap == .butt && $0.lineJoin == .round })
    }

    // The two joins go through the String Catalog and keep the order the content spec gives (7.8)

    @Test func theDetailLineAndTheSpokenLineJoinTheirPartsInTheSpecOrder() {
        #expect(NearYouList.detailText(name: "N", time: "T") == "N · T")
        #expect(NearYouList.spokenText(title: "A", name: "N", time: "T") == "A, N, T")
    }

    @Test func bothJoinsAreKeysInTheUsoolUIStringCatalogWithPositionalPlaceholders() throws {
        let catalog = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/UsoolUI/Resources/Localizable.xcstrings")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any]
        let strings = try #require(json?["strings"] as? [String: Any])
        for (key, value) in [("nearYou.row.detail", "%1$@ · %2$@"), ("nearYou.row.spoken", "%1$@, %2$@, %3$@")] {
            let entry = try #require(strings[key] as? [String: Any], "missing key \(key)")
            let localizations = entry["localizations"] as? [String: Any]
            let english = (localizations?["en"] as? [String: Any])?["stringUnit"] as? [String: Any]
            #expect(english?["value"] as? String == value)
        }
    }

    // Behaviour: rows are information, not buttons (PRD 6.16 gives them no action)

    @Test func rowsHaveNoButton() {
        #expect(ViewProbe(list(emptyWithAction: true)).buttons.isEmpty)
        // Positive control: the same probe sees the button the empty state shows when there are no rows.
        #expect(ViewProbe(list(rows: [], emptyWithAction: true)).buttons.count == 1)
    }

    @Test func anEmptyListShowsTheEmptyStateInsteadOfRows() {
        let empty = ViewProbe(list(rows: []))
        #expect(empty.texts.contains(Samples.emptyCircleNoPartnersTitle))
        #expect(!empty.texts.contains(Samples.circleNearYouJumuah))
        let filled = ViewProbe(list())
        #expect(!filled.texts.contains(Samples.emptyCircleNoPartnersTitle))
        #expect(filled.texts.contains(Samples.circleNearYouJumuah))
    }

    // Accessibility, read off the view

    @Test func eachRowIsOneElementThatReadsTitleNameAndTime() {
        let spoken = NearYouList.spokenText(
            title: Samples.circleNearYouJumuah, name: Samples.syntheticPartnerName, time: Self.jumuahTime
        )
        let row = ViewProbe(NearYouRow(row: jumuah))
        let labelled = row.attachments.filter { $0.label == spoken }
        #expect(labelled.count == 1)
        // The children are ignored (one element, not the tile and two lines) and the row is not a button.
        #expect(row.attachments.contains { $0.behavior?.lowercased().contains("ignore") == true })
        #expect(!labelled.contains { $0.traits.contains("button") })
        // Positive control: the content alone has neither the label nor the grouping.
        let bare = ViewProbe(NearYouRowContent(row: jumuah))
        #expect(bare.attachments.filter { $0.label == spoken }.isEmpty)
        #expect(!bare.attachments.contains { $0.behavior?.lowercased().contains("ignore") == true })
    }

    @Test func theHeadingIsTheOnlyHeaderAndTheTileIsDecorative() {
        let probe = ViewProbe(list())
        #expect(probe.hasHeader(containing: Samples.circleNearYouTitle))
        #expect(!probe.hasHeader(containing: Samples.circleNearYouJumuah))
        #expect(ViewProbe(NearYouRowContent(row: circle)).everyImageIsHidden)
    }

    @Test func rowsAreAtLeast44PointsTallAndEightPointsApart() {
        for row in [jumuah, circle] {
            let height = HostedSize.size(of: NearYouRow(row: row), width: SnapshotDevice.iPhoneSE.width).height
            #expect(height >= 44, "\(row.id) is \(height) pt tall")
        }
        #expect(NearYouMetrics.rowSpacing >= 8)
    }

    @Test func textAndIconsMeetContrastOnTheirFills() {
        #expect(Contrast.ratio(NearYouMetrics.titleColor, UsoolColor.Surface.card) >= 4.5)
        #expect(Contrast.ratio(NearYouMetrics.detailColor, UsoolColor.Surface.card) >= 4.5)
        for kind in NearYouList.RowKind.allCases {
            #expect(Contrast.ratio(kind.iconColor, kind.tint) >= 3, "\(kind)")
        }
    }
}
