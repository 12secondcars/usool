import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// H-42 (j), G2-77. The catalog audit reports "Contrast failed" with no element at AX5 in three sections: DataTable
/// section 1 (part 2 of 2), PrayerTimeCard section 3 (part 2 of 2) and StageAccordion section 1 (part 2 of 3). Before
/// the findings are approved, this measures every text and every mark that carries meaning in each whole section.
///
/// Each section is rendered as the catalog page lays it out: the page's own view, its `Group(subviews:)` child at the
/// section's index, 20 pt of padding, 24 pt of room above, 402 pt wide (the audit device), light, AX5. The hosted
/// accessibility tree of the same view gives each element's frame (VoiceOver's own rectangles). Inside a frame, a text
/// run is found by its foreground token: the stroke-interior pixels of that colour, and the flat surface pixels within
/// 2 pt of them. A group is held to the contrast of its token against its surface, and to the worst contrast between
/// any rendered stroke pixel and any surface pixel beside it.
///
/// A search that finds nothing cannot pass: every group needs at least 100 stroke pixels a run, as many separate
/// lines as it has runs and no surface it did not list, and the texts measured must equal the texts the section shows
/// (counted from its data). The rows of the report are attached to each test (`H-42 j contrast: ...`).
///
/// Thresholds: 4.5 for every text (AX5 text is large, which WCAG 1.4.3 would pass at 3, but 4.5 is asserted), 3 for
/// marks that carry meaning (WCAG 1.4.11).
@MainActor
@Suite("Audit section contrast (H-42 j)")
struct AuditSectionContrastTests {
    static let width: CGFloat = 402
    private typealias Token = ContrastToken
    private typealias Item = ContrastItem

    /// The section at `index` of a catalog page's content, laid out as `AuditSectionsPage` lays it out.
    private func section<Content: View>(_ index: Int, of content: Content) -> some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[12]) {
            Group(subviews: content) { subviews in
                subviews[index].padding(.top, UsoolSpace.scale[11])
            }
        }
        .padding(UsoolSpace.scale[10])
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private struct Rendered {
        let checker: SectionContrastChecker
        let nodes: [AccessibilityNode]

        var measure: SectionContrastMeasure { checker.measure }

        func frame(containing snippet: String) -> CGRect {
            let found = nodes.filter { ($0.label ?? "").contains(snippet) || ($0.value ?? "").contains(snippet) }
            #expect(found.count == 1, "elements containing \(snippet): \(found.count) of \(nodes.count)")
            return found.first?.frame ?? .zero
        }
    }

    private func render<V: View>(_ view: V) throws -> Rendered {
        let probe = try #require(PixelProbe(view, textSize: .ax5))
        let hosted = view.frame(maxHeight: .infinity, alignment: .top)
        let nodes = accessibilityNodes(of: hosted, width: Self.width, textSize: .ax5)
        return Rendered(checker: SectionContrastChecker(measure: SectionContrastMeasure(probe: probe)), nodes: nodes)
    }

    // MARK: DataTable, section 1

    @Test func dataTableSectionOneTextsAreReadableAtAX5() throws {
        let rendered = try render(section(0, of: DataTableCatalogPage()))
        // The elements are the table's rows, each speaking "Fajr. Units: 2. First two: Cell text. Sittings: Cell text".
        let labels = rendered.nodes.compactMap(\.label)
        #expect(labels.count == 2, "rows read by VoiceOver: \(labels)")
        var declared = 0
        for label in labels {
            let parts = label.components(separatedBy: ". ")
            let name = try #require(parts.first)
            let pairs = parts.dropFirst().map { $0.components(separatedBy: ": ") }
            #expect(pairs.allSatisfy { $0.count == 2 }, "a column and a value in each of \(parts)")
            let columns = pairs.map { $0[0] }, values = pairs.map { $0.last ?? "" }
            let frame = rendered.frame(containing: name)
            // The first cell is bold primary, each column name is micro muted, each value is body.
            rendered.checker.check(.text("DataTable", [name], .primary, on: .card), in: frame)
            rendered.checker.check(.text("DataTable", columns, .muted, on: .card), in: frame)
            rendered.checker.check(.text("DataTable", values, .body, on: .card), in: frame)
            declared += 1 + columns.count + values.count
        }
        // At AX5 each row is a stack: its name, then each other column's name and value. 2 rows of 4 cells show
        // 2 names, and 3 column names and 3 values in each row: 14 texts, all of them measured.
        let shown = labels.count * (1 + 2 * 3)
        #expect(declared == shown && rendered.checker.texts == shown, "declared \(declared), measured \(shown)")
    }

    /// The rule between the rows and the card's edge are decorative: each row is its own element (read one by one) and
    /// the rows are 24 pt apart, so nothing is needed to tell them apart. Their ratios are recorded, not held to 3, and
    /// the rule is checked to be out of VoiceOver's way.
    @Test func dataTableDividerIsDecorative() throws {
        let rendered = try render(section(0, of: DataTableCatalogPage()))
        let divider = Contrast.ratio(UsoolDivider.color, UsoolColor.Surface.card)
        let edge = Contrast.ratio(UsoolColor.Border.default, UsoolColor.Surface.canvas)
        Attachment.record("ROW | DataTable | decorative | divider | Border.subtle | Surface.card | \(divider) | EXEMPT")
        Attachment.record("ROW | DataTable | decorative | edge | Border.default | Surface.canvas | \(edge) | EXEMPT")
        #expect(ViewProbe(UsoolDivider()).attachments.contains { $0.isHidden == true })
        #expect(rendered.nodes.count == 2, "two row elements, none for the rule: \(rendered.nodes.count)")
    }

    // MARK: PrayerTimeCard, section 3

    @Test func prayerTimeCardSectionThreeTextsAtAX5() throws {
        typealias Samples = PreviewSamples
        let rendered = try render(section(2, of: PrayerTimeCardCatalogPage()))
        let index = 2
        let names = rendered.frame(containing: Samples.prayerEnglish[index])
        let time = rendered.frame(containing: Samples.prayerTimes[index])
        let arabic = rendered.frame(containing: Samples.prayerArabic[index])
        let window = rendered.frame(containing: Samples.prayerWindows[index])
        let units = UnitBlocks.line(
            units: Samples.prayerUnits[index], firstTwoAloud: Samples.prayerAloud[index],
            locale: SnapshotSettings.locale
        )
        let checker = rendered.checker
        checker.check(.text("PrayerTimeCard", [Samples.prayerNames[index]], .primary, on: .card), in: names)
        let english = " \u{B7} " + Samples.prayerEnglish[index]
        checker.check(.text("PrayerTimeCard", [english, units], .muted, on: .card), in: names)
        checker.check(.text("PrayerTimeCard", [Samples.prayerTimes[index]], .primary, on: .card), in: time)
        checker.check(.text("PrayerTimeCard", [Samples.prayerArabic[index]], .green, on: .card), in: arabic)
        checker.check(.text("PrayerTimeCard", [Samples.prayerWindows[index]], .secondary, on: .card), in: window)
        #expect(rendered.nodes.count == 4, "elements read: \(rendered.nodes.compactMap(\.label))")
        // 6 texts are shown: the name, the English name, the units line, the time, the Arabic name and the window.
        #expect(checker.texts == 6, "texts measured: \(checker.texts)")
    }

    /// The marks on the card. Both are below 3:1 and are recorded as findings (not held to 3, and pinned so a change
    /// shows): the next prayer's 2 pt gold outline, which is the only visual sign of "next", and the light unit
    /// blocks, which the line of words under the name repeats and VoiceOver skips.
    @Test func prayerTimeCardSectionThreeMarksAreRecordedAtAX5() throws {
        typealias Samples = PreviewSamples
        let rendered = try render(section(2, of: PrayerTimeCardCatalogPage()))
        let index = 2
        let checker = rendered.checker
        let whole = CGRect(x: 0, y: 0, width: Self.width, height: rendered.measure.probe.pointSize.height)
        let outline = checker.check(
            .mark(
                "PrayerTimeCard", "next-prayer outline, 2 pt", .brandGold, on: .canvas, alsoOn: [.card], holds: false
            ),
            in: whole
        )
        #expect(outline.tokens < ContrastItem.nonText && outline.tokens > 2.7, "outline \(outline.tokens)")
        let names = rendered.frame(containing: Samples.prayerEnglish[index])
        let window = rendered.frame(containing: Samples.prayerWindows[index])
        let top = names.maxY + rendered.frame(containing: Samples.prayerTimes[index]).height
        let blocks = CGRect(x: names.minX, y: top, width: Self.width - names.minX, height: window.minY - top)
        let silent = Token(
            name: "Brand.green @25%", rgb: PixelProbe.RGB(UsoolColor.Brand.green).blended(0.25, over: Token.card.rgb)
        )
        let light = checker.check(
            .mark("PrayerTimeCard", "unit blocks, silent", silent, on: .card, holds: false), in: blocks
        )
        #expect(light.tokens < ContrastItem.nonText && light.tokens > 1.3, "silent blocks \(light.tokens)")
        let words = UnitBlocks.voiceText(firstTwoAloud: false, locale: SnapshotSettings.locale)
        #expect(UnitBlocks.line(units: 4, firstTwoAloud: false, locale: SnapshotSettings.locale).hasSuffix(words))
    }

    // MARK: StageAccordion, section 1

    private struct StageFrames {
        let header: CGRect
        let about: CGRect
        let rows: [CGRect]
        let disc: CGRect
        let chevron: CGRect
    }

    private func stageFrames(_ rendered: Rendered, _ stage: PathSampleStage) throws -> StageFrames {
        let header = rendered.frame(containing: stage.title)
        let disc = try #require(rendered.measure.solidBounds(of: Token.green.rgb, in: header), "badge disc")
        return StageFrames(
            header: header, about: rendered.frame(containing: stage.about),
            rows: stage.lessons.map { rendered.frame(containing: $0.title) }, disc: disc,
            chevron: CGRect(x: disc.maxX, y: disc.minY, width: Self.width - disc.maxX, height: disc.height)
        )
    }

    private func checkStageHeader(_ rendered: Rendered, _ stage: PathSampleStage, _ frames: StageFrames) {
        let checker = rendered.checker
        let done = StageAccordionText.doneText(
            done: stage.lessonCount, of: stage.lessonCount, locale: SnapshotSettings.locale
        )
        let header = frames.header, chevron = frames.chevron
        checker.check(
            .text("StageAccordion", [String(stage.number)], .white, on: .green), in: frames.disc.insetBy(dx: 6, dy: 6)
        )
        checker.check(.text("StageAccordion", [stage.dimensionLabel], .gold, on: .card), in: header, excluding: chevron)
        checker.check(.text("StageAccordion", [stage.title], .primary, on: .card), in: header, excluding: chevron)
        checker.check(.text("StageAccordion", [done], .muted, on: .card), in: header, excluding: chevron)
        checker.check(.text("StageAccordion", [stage.about], .secondary, on: .card), in: frames.about)
        checker.check(.mark("StageAccordion", "chevron", .muted, on: .card), in: chevron)
        let first = frames.rows.first?.minY ?? 0
        let bar = CGRect(
            x: frames.about.minX, y: frames.about.maxY, width: Self.width - frames.about.minX,
            height: first - frames.about.maxY
        )
        checker.check(.mark("StageAccordion", "progress fill, complete", .green, on: .card), in: bar)
    }

    @Test func stageAccordionSectionOneTextsAndMarksAtAX5() throws {
        let stage = PathSample.stage1
        let rendered = try render(section(0, of: StageAccordionCatalogPage()))
        // 1 header + 1 about + 4 rows.
        #expect(rendered.nodes.count == 2 + stage.lessons.count, "elements: \(rendered.nodes.compactMap(\.label))")
        let frames = try stageFrames(rendered, stage)
        checkStageHeader(rendered, stage, frames)
        // Every row's disc starts at the row's left edge. The first row has no tag, so its disc sets how far the
        // search goes (a tag's thick letters would otherwise pass for part of a disc).
        let firstRow = try #require(frames.rows.first)
        let probeArea = CGRect(origin: firstRow.origin, size: CGSize(width: 90, height: firstRow.height))
        let firstDisc = try #require(rendered.measure.solidBounds(of: Token.green.rgb, in: probeArea), "first disc")
        var tags = 0
        for (lesson, frame) in zip(stage.lessons, frames.rows) {
            let area = CGRect(
                x: frame.minX, y: frame.minY, width: firstDisc.maxX - firstRow.minX, height: frame.height
            )
            let icon = try #require(rendered.measure.solidBounds(of: Token.green.rgb, in: area), "done disc")
            let checker = rendered.checker
            checker.check(.text("StageAccordion", [lesson.title], .primary, on: .card), in: frame, excluding: icon)
            if lesson.isEssential {
                tags += 1
                let tag = Item.text("StageAccordion", [PathSample.essentialLabel], .green, on: .greenTint)
                checker.check(tag, in: frame, excluding: icon)
            }
            checker.check(.mark("StageAccordion", "done disc", .green, on: .card), in: icon.insetBy(dx: -4, dy: -4))
            checker.check(.mark("StageAccordion", "done tick", .white, on: .green), in: icon.insetBy(dx: 6, dy: 6))
        }
        // 10 texts: the badge number, the label, the title, the count, the about text, 4 titles and 1 tag.
        let shown = 5 + stage.lessons.count + stage.lessons.filter(\.isEssential).count
        let measured = rendered.checker.texts
        #expect(tags == 1 && shown == 10 && measured == shown, "shown \(shown), measured \(measured)")
    }
}
