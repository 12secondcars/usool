import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-34: `FlowLayout` places each item with the proposal it measured it with, so a label wider than the row wraps
/// inside its chip instead of being drawn on one line past the right edge (with the wrapped height reserved).
@MainActor
@Suite("FlowLayout wrapping")
struct FlowLayoutWrappingTests {
    /// The label `ChipTests` already uses for a chip that must wrap.
    static let longLabel = "A rather long answer that has to wrap"

    private func report(_ painted: Int?, _ what: String) {
        guard let painted else {
            Issue.record("\(what) did not render")
            return
        }
        #expect(painted == 0, "\(what): \(painted) pixels of the right margin were painted over")
    }

    @Test func aLongChipGroupLabelLeavesTheRightMarginClearAtAX5On375Points() {
        let group = ChipGroup(
            options: [
                .init(id: "long", label: Self.longLabel, school: .hanafi),
                .init(id: "maliki", label: "Maliki", school: .maliki),
            ],
            selection: "long", accessibilityLabel: "School of law", onSelect: { _ in }
        )
        report(MarginProbe.paintedPixelsInRightMargin(of: group), "ChipGroup")
    }

    @Test func wordLinksLeaveTheRightMarginClearAtAX5On375Points() {
        let links = WordLinks(words: WordLinks.Word.samples, onSelect: { _ in })
        report(MarginProbe.paintedPixelsInRightMargin(of: links), "WordLinks")
    }

    @Test func recipientGridLeavesTheRightMarginClearAtAX5On375Points() {
        let grid = RecipientGrid(title: PreviewSamples.recipientsTitle, items: PreviewSamples.recipientsItems)
        report(MarginProbe.paintedPixelsInRightMargin(of: grid), "RecipientGrid")
    }
}
