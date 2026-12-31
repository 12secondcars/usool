import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-75. The list used `ViewThatFits` to choose between a row of columns and a stack. The two were different view
/// trees, so at the size where the choice flipped the rows were new views, and the accessibility audit reported every
/// label and time as "Dynamic Type font sizes are partially unsupported" (three or four spans; one span never flips).
/// One layout now decides, and the rows are the same views at every size.
@MainActor
@Suite("AvoidTimesList one tree")
struct AvoidTimesListOneTreeTests {
    private typealias Samples = PreviewSamples

    private func list(count: Int) -> AvoidTimesList {
        AvoidTimesList(
            title: Samples.avoidTitle,
            items: (0..<count).map {
                .init(
                    label: Samples.avoidLabels[$0 % 3], span: Samples.avoidSpans[$0 % 3],
                    spokenSpan: Samples.avoidSpokenSpans[$0 % 3]
                )
            }
        )
    }

    @Test func thereIsNoSwitchBetweenTwoTrees() {
        var names: [String] = []
        ViewProbe.walk(list(count: 3), intoBodies: true) { node, _ in names.append(String(describing: type(of: node))) }
        #expect(names.contains { $0.hasPrefix("Card<") }, "positive control: the walk reaches the card")
        #expect(!names.contains { $0.contains("ViewThatFits") }, "\(names)")
    }

    private let line: CGFloat = 335

    @Test("the spans stack, one per line, when the columns do not fit")
    func stacksWhenTheyDoNotFit() {
        let rows = list(count: 3).rowViews
        let one = LayoutMeasure.size(of: rows[0], width: nil).height
        let narrow = LayoutMeasure.size(of: list(count: 3).columnsRow, width: 180)
        #expect(narrow.height > one * 2.5, "three lines expected, got \(narrow)")
        let wide = LayoutMeasure.size(of: list(count: 3).columnsRow, width: line)
        #expect(wide.height < one * 1.5, "one line expected, got \(wide)")
    }
}
