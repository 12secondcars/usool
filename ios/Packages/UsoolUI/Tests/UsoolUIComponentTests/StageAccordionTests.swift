import SwiftUI
import Testing
import UIKit
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("StageAccordion")
struct StageAccordionTests {
    private static let locale = SnapshotSettings.locale
    private static let canvas = PixelProbe.RGB(UsoolColor.Surface.canvas)

    private func rows(_ stage: PathSampleStage, _ states: [LessonRow.State]) -> some View {
        ForEach(Array(stage.lessons.enumerated()), id: \.offset) { index, lesson in
            LessonRow(
                title: lesson.title, position: index + 1, of: stage.lessonCount, state: states[index],
                essentialLabel: lesson.isEssential ? PathSample.essentialLabel : nil, action: {}
            )
        }
    }

    private func accordion(
        _ stage: PathSampleStage, badge: StageBadge, done: Int, expanded: Bool = true,
        states: [LessonRow.State], onChange: @escaping (Bool) -> Void = { _ in }
    ) -> StageAccordion<some View> {
        StageAccordion(
            number: stage.number, badge: badge, dimensionLabel: stage.dimensionLabel, title: stage.title,
            doneCount: done, lessonCount: stage.lessonCount, about: stage.about, isExpanded: expanded,
            onExpandedChange: onChange, lessons: { rows(stage, states) }
        )
    }

    private var complete: some View {
        accordion(PathSample.stage1, badge: .complete, done: 4, states: [.done, .done, .done, .done])
    }

    private var partial: some View {
        accordion(PathSample.stage3, badge: .partial, done: 2, states: [.done, .done, .current, .notStarted])
    }

    private var notStarted: some View {
        accordion(
            PathSample.stage3, badge: .none, done: 0, states: [.notStarted, .notStarted, .notStarted, .notStarted]
        )
    }

    private var collapsed: some View {
        accordion(
            PathSample.stage3, badge: .partial, done: 2, expanded: false,
            states: [.done, .done, .current, .notStarted]
        )
    }

    private func page(_ content: some View) -> some View {
        VStack(spacing: UsoolSpace.scale[8]) { content }.padding(UsoolSpace.scale[10])
    }

    // Snapshots

    @Test func completeExpandedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(complete), name: "stageaccordion_complete", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func partialExpandedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(partial), name: "stageaccordion_partial", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func notStartedExpandedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(notStarted), name: "stageaccordion_none", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func collapsedAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: page(collapsed), name: "stageaccordion_collapsed", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func pressedHeaderAtDefaultAndAX3() {
        assertSnapshot(
            of: page(
                StageAccordionHeaderFace(
                    number: 3, badge: .partial, dimensionLabel: PathSample.stage3.dimensionLabel,
                    title: PathSample.stage3.title, doneCount: 2, lessonCount: 13, isExpanded: true, isPressed: true
                )
            ),
            name: "stageaccordion_pressed", devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func holdsAtAX5() {
        assertSnapshot(
            of: page(partial), name: "stageaccordion_partial", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: page(collapsed), name: "stageaccordion_collapsed", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
        assertSnapshot(
            of: page(complete), name: "stageaccordion_complete", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour: the component holds no state, so the closure gets the opposite of the input.

    @Test func theHeaderCallsTheClosureWithTheOppositeOfTheInput() {
        var asked: [Bool] = []
        for expanded in [true, false] {
            accordion(
                PathSample.stage1, badge: .none, done: 0, expanded: expanded,
                states: [.done, .done, .done, .done],
                onChange: { asked.append($0) }
            ).requestToggle()
        }
        #expect(asked == [false, true])
    }

    // Accessibility, read from the elements the hosted view attaches.

    private func header(of view: some View) throws -> AccessibilityNode {
        let nodes = accessibilityNodes(of: view)
        return try #require(nodes.first { $0.traits.contains(.button) }, "nodes: \(nodes)")
    }

    @Test func theHeaderIsOneButtonSayingTheStageTheDoneCountTheBadgeAndWhetherItIsOpen() throws {
        let node = try header(of: partial)
        let label = try #require(node.label)
        #expect(label.contains("Stage 3"))
        #expect(label.contains(PathSample.stage3.title))
        #expect(label.contains(PathSample.stage3.dimensionLabel))
        let value = try #require(node.value)
        #expect(value.contains("2 of 13 done"), "\(value)")
        #expect(value.contains("In progress"), "\(value)")
        #expect(value.contains("Expanded"), "\(value)")
        let closed = try #require(try header(of: collapsed).value)
        #expect(closed.contains("Collapsed") && !closed.contains("Expanded"), "\(closed)")
    }

    @Test func theThreeBadgesAreThreeDifferentSentencesNotThreeColours() throws {
        let words = [
            try #require(try header(of: complete).value), try #require(try header(of: partial).value),
            try #require(try header(of: notStarted).value),
        ]
        #expect(Set(words).count == 3, "\(words)")
        #expect(words[0].contains("Complete"))
        #expect(words[1].contains("In progress"))
        #expect(words[2].contains("Not started"))
    }

    @Test func aCollapsedStageHidesItsAboutAndItsRowsFromVoiceOverAndAnExpandedOneShowsThem() throws {
        let open = accessibilityNodes(of: partial)
        let closed = accessibilityNodes(of: collapsed)
        // Header, the about text and four lesson rows when open; only the header when closed.
        #expect(open.count == 6, "\(open)")
        #expect(closed.count == 1, "\(closed)")
        #expect(open.contains { $0.label == PathSample.stage3.about })
        #expect(!closed.contains { $0.label == PathSample.stage3.about })
        // The bar repeats the count the header already speaks, so it is not a stop of its own.
        #expect(!open.contains { $0.label == "Progress" })
    }

    @Test func theDoneCountAndTheStageWordsHaveKeyStyleCatalogKeysWithDefaults() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(CatalogReader.value(for: "StageAccordion.done", in: catalog) == "%1$lld of %2$lld done")
        #expect(CatalogReader.value(for: "StageAccordion.stage", in: catalog) == "Stage %lld")
        #expect(CatalogReader.value(for: "StageAccordion.badge.complete", in: catalog) == "Complete")
        #expect(CatalogReader.value(for: "StageAccordion.badge.partial", in: catalog) == "In progress")
        #expect(CatalogReader.value(for: "StageAccordion.badge.none", in: catalog) == "Not started")
        #expect(CatalogReader.value(for: "StageAccordion.expanded", in: catalog) == "Expanded")
        #expect(CatalogReader.value(for: "StageAccordion.collapsed", in: catalog) == "Collapsed")
    }

    @Test func aFailedLookupSpeaksTheDefaultWordsAndNeverAKey() {
        let empty = Bundle(for: BundleToken.self)
        let locale = Self.locale
        let spoken = [
            StageAccordionText.doneText(done: 2, of: 13, locale: locale, bundle: empty),
            StageAccordionText.spokenStage(3, locale: locale, bundle: empty),
            StageAccordionText.spokenBadge(.partial, locale: locale, bundle: empty),
            StageAccordionText.spokenExpansion(isExpanded: true, locale: locale, bundle: empty),
        ]
        #expect(spoken == ["2 of 13 done", "Stage 3", "In progress", "Expanded"])
        #expect(!spoken.contains { $0.contains("StageAccordion") })
    }

    // Size and layout

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func theHeaderIsAtLeast44PointsTallAndTheCardFillsTheWidth(size: SnapshotTextSize) {
        let header = StageAccordionHeaderFace(
            number: 1, badge: .none, dimensionLabel: PathSample.stage1.dimensionLabel,
            title: PathSample.stage1.title, doneCount: 0, lessonCount: 4, isExpanded: true, isPressed: false
        )
        let fitted = fittedSize(of: header, width: 375, textSize: size)
        #expect(fitted.height >= 44 && fitted.width == 375, "\(size): \(fitted)")
        #expect(fittedSize(of: collapsed, width: 375, textSize: size).width == 375)
    }

    // Every word of every stage name and label stays whole at AX5 on the narrowest phone, each in its own role (a
    // title word as the title, a label word as the uppercase label). The words come from content/stages.yaml, read
    // here, not typed.
    @Test func noWordOfAnyStageTitleOrLabelBreaksAtAX5On375() throws {
        var checked = 0
        for field in ["title", "dimLabel"] {
            for text in try Self.stageField(field) {
                for word in text.split(separator: " ").map(String.init) {
                    let view = field == "title"
                        ? headerWith(title: word, dimension: "x") : headerWith(title: "x", dimension: word)
                    let cramped = fittedSize(of: view, width: 375, textSize: .ax5).height
                    let roomy = fittedSize(of: view, width: 4000, textSize: .ax5).height
                    #expect(abs(cramped - roomy) < 0.5, "\(field) \"\(word)\": \(cramped) vs \(roomy)")
                    checked += 1
                }
            }
        }
        #expect(checked > 15, "read \(checked) words")
    }

    // Positive control for the measurement: a word that cannot fit does break, and the test sees it.
    @Test func theWordMeasurementSeesAWordThatBreaks() {
        let tooLong = String(repeating: "W", count: 40)
        let cramped = fittedSize(of: headerWith(title: tooLong, dimension: "x"), width: 375, textSize: .ax5)
        let roomy = fittedSize(of: headerWith(title: tooLong, dimension: "x"), width: 4000, textSize: .ax5)
        #expect(cramped.height > roomy.height + 1)
    }

    @Test func theLongestAboutTextWrapsAtSpacesAndStaysInsideAtAX5() throws {
        let about = try Self.stageField("about").max { $0.count < $1.count }
        let longest = try #require(about)
        let wide = StageAccordion(
            number: 7, badge: .none, dimensionLabel: "x", title: "x", doneCount: 0, lessonCount: 8, about: longest,
            isExpanded: true, onExpandedChange: { _ in }, lessons: { EmptyView() }
        )
        let fitted = fittedSize(of: wide, width: 375, textSize: .ax5)
        #expect(fitted.width <= 375, "\(fitted)")
        // The about text is as wide as a word of it needs and no wider than the card: a long word would show here.
        for word in longest.split(separator: " ").map(String.init) {
            let cramped = fittedSize(of: aboutOnly(word), width: 375, textSize: .ax5).height
            let roomy = fittedSize(of: aboutOnly(word), width: 4000, textSize: .ax5).height
            #expect(abs(cramped - roomy) < 0.5, "\"\(word)\": \(cramped) vs \(roomy)")
        }
    }

    private func headerWith(title: String, dimension: String) -> some View {
        StageAccordionHeaderFace(
            number: 7, badge: .none, dimensionLabel: dimension, title: title, doneCount: 0, lessonCount: 8,
            isExpanded: true, isPressed: false
        )
        .padding(UsoolSpace.scale[10])
    }

    private func aboutOnly(_ word: String) -> some View {
        StageAccordion(
            number: 7, badge: .none, dimensionLabel: "x", title: "x", doneCount: 0, lessonCount: 8, about: word,
            isExpanded: true, onExpandedChange: { _ in }, lessons: { EmptyView() }
        )
        .padding(UsoolSpace.scale[10])
    }
}

extension StageAccordionTests {
    // Design, read from what is drawn. The badge is the 40 pt disc 16 pt in from the card's left edge, in the top
    // 90 pt of the card; the colour is looked for anywhere in that box.

    private func drawn(_ view: some View) throws -> PixelProbe {
        try #require(PixelProbe(view.padding(UsoolSpace.scale[10])))
    }

    private var badgeBox: CGRect {
        CGRect(x: UsoolSpace.scale[10] + 16, y: UsoolSpace.scale[10] + 14, width: 40, height: 76)
    }

    @Test func theBadgeIsGreenWhenCompleteGoldTintWhenPartialAndMutedWhenNot() throws {
        let cases: [(view: AnyView, fill: Color)] = [
            (AnyView(complete), UsoolColor.Green.s700), (AnyView(partial), UsoolColor.Surface.goldTint),
            (AnyView(notStarted), UsoolColor.Surface.muted),
        ]
        for (index, item) in cases.enumerated() {
            let found = try drawn(item.view).nearest(to: .init(item.fill), in: badgeBox)
            #expect(found.distance(to: .init(item.fill)) <= 2, "case \(index): \(found)")
        }
        // Positive control: a partial stage has no green disc and a complete one has no gold-tint disc.
        let notGreen = try drawn(partial).nearest(to: .init(UsoolColor.Green.s700), in: badgeBox)
        #expect(notGreen.distance(to: .init(UsoolColor.Green.s700)) > 10)
        let notTint = try drawn(complete).nearest(to: .init(UsoolColor.Surface.goldTint), in: badgeBox)
        #expect(notTint.distance(to: .init(UsoolColor.Surface.goldTint)) > 5)
    }

    @Test func theBadgeNumberMeetsTextContrastInEveryState() throws {
        let cases: [(view: AnyView, badge: StageBadge)] = [
            (AnyView(complete), .complete), (AnyView(partial), .partial), (AnyView(notStarted), .none),
        ]
        for item in cases {
            let pixels = try drawn(item.view)
            let text = pixels.nearest(to: .init(item.badge.numberColor), in: badgeBox)
            #expect(text.distance(to: .init(item.badge.numberColor)) <= 4, "number \(text)")
            let ratio = text.contrast(with: .init(item.badge.fill))
            #expect(ratio >= 4.5, "contrast \(ratio)")
        }
    }

    /// The bar's own rect inside `drawn(...)`: under the header (the collapsed accordion's height) and under the about
    /// text, which is measured as the accordion draws it (caption style on the declared line height, 8 pt in from the
    /// card's sides). The page puts the card `scale[10]` in from the picture's edges.
    private func barBox(_ stage: PathSampleStage, badge: StageBadge) -> CGRect {
        let page = UsoolSpace.scale[10]
        let cardWidth = SnapshotDevice.iPhone17.width - 2 * page
        let side = UsoolSpace.scale[8]
        let header = fittedSize(
            of: accordion(stage, badge: badge, done: 0, expanded: false, states: []), width: cardWidth
        ).height
        let about = fittedSize(
            of: UsoolText(verbatim: stage.about, style: .caption, lineHeight: .declared), width: cardWidth - 2 * side
        ).height
        return CGRect(
            x: page + side, y: page + header + about + UsoolSpace.scale[6], width: cardWidth - 2 * side,
            height: ProgressBar.Thickness.compact.points
        )
    }

    // The progress bar: gold until the stage is complete, green.700 when it is (ADR 025). The probe reads only the
    // bar's own rect. The badge and the lesson discs are green.700 and a current lesson's ring is gold, so a probe
    // anywhere else in the card passes on the wrong bar colour.
    @Test func theBarIsGoldWhilePartialAndGreenWhenComplete() throws {
        let partialBar = barBox(PathSample.stage3, badge: .partial)
        let completeBar = barBox(PathSample.stage1, badge: .complete)
        let noneBar = barBox(PathSample.stage3, badge: .none)
        let partialPixels = try drawn(partial)
        let completePixels = try drawn(complete)
        let nonePixels = try drawn(notStarted)
        let gold = PixelProbe.RGB(UsoolColor.Brand.gold)
        let green = PixelProbe.RGB(UsoolColor.Green.s700)
        let brandGreen = PixelProbe.RGB(UsoolColor.Brand.green)
        let partialGold = partialPixels.nearest(to: gold, in: partialBar)
        let completeGreen = completePixels.nearest(to: green, in: completeBar)
        #expect(partialGold.distance(to: gold) <= 2, "partial \(partialGold)")
        #expect(completeGreen.distance(to: green) <= 2, "complete \(completeGreen)")
        // Controls in the same rects: no green.700 in the partial or the not-started bar, no gold in the complete
        // bar, and the complete bar is green.700, not brand green (the two differ by 22 on the largest channel).
        let partialNoGreen = partialPixels.nearest(to: green, in: partialBar)
        let noneNoGreen = nonePixels.nearest(to: green, in: noneBar)
        let completeNoGold = completePixels.nearest(to: gold, in: completeBar)
        let completeNotBrand = completePixels.nearest(to: brandGreen, in: completeBar)
        #expect(partialNoGreen.distance(to: green) > 10, "partial \(partialNoGreen)")
        #expect(noneNoGreen.distance(to: green) > 10, "not started \(noneNoGreen)")
        #expect(completeNoGold.distance(to: gold) > 10, "complete \(completeNoGold)")
        #expect(completeNotBrand.distance(to: brandGreen) > 10, "complete \(completeNotBrand)")
        // The rect is the bar and not something near it: the rows just above and below it are the card's white.
        for (box, pixels) in [(partialBar, partialPixels), (completeBar, completePixels)] {
            let above = pixels.color(x: box.midX, y: box.minY - 1)
            let below = pixels.color(x: box.midX, y: box.maxY + 1)
            #expect(above.distance(to: .init(UsoolColor.Surface.card)) <= 2, "above \(above)")
            #expect(below.distance(to: .init(UsoolColor.Surface.card)) <= 2, "below \(below)")
        }
    }

    @Test func theBarStyleIsGreenOnlyForACompleteStage() {
        #expect(accordion(PathSample.stage1, badge: .complete, done: 4, states: []).barStyle == .green)
        #expect(accordion(PathSample.stage3, badge: .partial, done: 2, states: []).barStyle == .gold)
        #expect(accordion(PathSample.stage3, badge: .none, done: 0, states: []).barStyle == .gold)
    }

    @Test func theCardIsWhiteWithTheDefaultBorder() throws {
        let pixels = try drawn(collapsed)
        let inner = pixels.color(x: UsoolSpace.scale[10] + 100, y: UsoolSpace.scale[10] + 3)
        #expect(inner.distance(to: .init(UsoolColor.Surface.card)) <= 2, "\(inner)")
        let edge = pixels.color(x: UsoolSpace.scale[10] + 0.5, y: UsoolSpace.scale[10] + 40)
        #expect(edge.distance(to: .init(UsoolColor.Border.default)) <= 2, "\(edge)")
    }

    // MARK: - Content read for the test (never typed)

    private static func stageField(_ name: String, filePath: String = #filePath) throws -> [String] {
        let url = URL(fileURLWithPath: filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("content/stages.yaml")
        let text = try String(contentsOf: url, encoding: .utf8)
        return text.split(separator: "\n").compactMap { line -> String? in
            let prefix = "  \(name): "
            guard line.hasPrefix(prefix) else { return nil }
            return String(line.dropFirst(prefix.count))
        }
    }
}

/// A class whose bundle is the test bundle, which holds no `StageAccordion.*` keys.
private final class BundleToken {}
