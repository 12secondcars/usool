import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

extension AuditSectionContrastTests {
    // MARK: StageAccordion, section 2 (the partly done stage)

    /// H-42 (j) for StageAccordion section 2 (30 Dec 2026): the audit reports the elementless contrast finding here
    /// too, and on some runs on the staticText '2 of 13 done'. Measured the way section 1 was: every text of the
    /// partly done stage at AX5, 4.5:1 each. The ticks of the two done rows are held to 3:1 as marks.
    @Test func stageAccordionSectionTwoTextsAndMarksAtAX5() throws {
        let stage = PathSample.stage3
        let goldTint = ContrastToken(name: "Surface.goldTint", color: UsoolColor.Surface.goldTint)
        let rendered = try render(section(1, of: StageAccordionCatalogPage()))
        // 1 header + 1 about + 4 rows.
        #expect(rendered.nodes.count == 2 + stage.lessons.count, "elements: \(rendered.nodes.compactMap(\.label))")
        let checker = rendered.checker
        let header = rendered.frame(containing: stage.title)
        let disc = try #require(rendered.measure.solidBounds(of: goldTint.rgb, in: header), "badge disc")
        // At AX5 the badge and the chevron share a row and the texts sit below it.
        let words = CGRect(x: header.minX, y: disc.maxY, width: header.width, height: header.maxY - disc.maxY)
        let done = StageAccordionText.doneText(done: 2, of: stage.lessonCount, locale: SnapshotSettings.locale)
        #expect(done == "2 of 13 done", "the recorded element's label: \(done)")
        checker.check(
            .text("StageAccordion", [String(stage.number)], .gold, on: goldTint), in: disc.insetBy(dx: 6, dy: 6)
        )
        checker.check(.text("StageAccordion", [stage.dimensionLabel], .gold, on: .card), in: words)
        checker.check(.text("StageAccordion", [stage.title], .primary, on: .card), in: words)
        checker.check(.text("StageAccordion", [done], .muted, on: .card), in: words)
        checker.check(
            .text("StageAccordion", [stage.about], .secondary, on: .card), in: rendered.frame(containing: stage.about)
        )
        var tags = 0
        for (index, lesson) in stage.lessons.enumerated() {
            // The about text also contains the first title's words, so the row is the other element that does.
            let rows = rendered.nodes.filter {
                ($0.label ?? "").contains(lesson.title) && !($0.label ?? "").contains(stage.about)
            }
            #expect(rows.count == 1, "row elements for \(lesson.title): \(rows.count)")
            let frame = try #require(rows.first).frame
            // The icon is the first thing in the row at AX5 (stacked); a done row has a green disc to exclude.
            let area = CGRect(origin: frame.origin, size: CGSize(width: 90, height: frame.height))
            let icon = rendered.measure.solidBounds(of: ContrastToken.green.rgb, in: area)
            checker.check(.text("StageAccordion", [lesson.title], .primary, on: .card), in: frame, excluding: icon)
            if lesson.isEssential {
                tags += 1
                let tag = ContrastItem.text("StageAccordion", [PathSample.essentialLabel], .green, on: .greenTint)
                checker.check(tag, in: frame, excluding: icon)
            }
            if let icon, index < 2 {
                checker.check(.mark("StageAccordion", "done disc", .green, on: .card), in: icon.insetBy(dx: -4, dy: -4))
                checker.check(.mark("StageAccordion", "done tick", .white, on: .green), in: icon.insetBy(dx: 6, dy: 6))
            }
        }
        // 12 texts: the badge number, the label, the title, the count, the about text, 4 titles and 3 tags.
        let shown = 5 + stage.lessons.count + stage.lessons.filter(\.isEssential).count
        #expect(tags == 3 && shown == 12 && checker.texts == shown, "shown \(shown), measured \(checker.texts)")
    }
}
