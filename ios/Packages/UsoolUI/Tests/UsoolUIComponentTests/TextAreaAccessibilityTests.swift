import SwiftUI
import Testing
@testable import UsoolUI

/// A vertical `TextField` is a `VerticalTextView`, and it takes its description from the prompt. The audit says
/// "Element has no description" for it when the prompt is empty (the report sheet's field has no placeholder), so the
/// field's name is set on the field itself, whatever the placeholder (G2-75). The hosted accessibility tree does not
/// expose the UIKit text view, so this reads the modifier the view attaches.
@MainActor
@Suite("TextArea accessibility")
struct TextAreaAccessibilityTests {
    private static let label = "What went wrong?"

    private func names(_ area: TextArea) -> [String] {
        ViewProbe(area).nonEmptyAttachments.filter { !$0.isHiddenByAncestor && $0.isHidden != true }
            .compactMap(\.label)
    }

    @Test(arguments: ["", "Write here"])
    func theFieldIsNamedByItsLabelWithOrWithoutAPlaceholder(placeholder: String) {
        let area = TextArea(label: Self.label, placeholder: placeholder, text: .constant(""))
        #expect(names(area) == [Self.label])
    }

    @Test func theAccessibilityOnlyInitNamesTheFieldToo() {
        let area = TextArea(accessibilityLabel: Self.label, placeholder: "", text: .constant(""))
        #expect(names(area) == [Self.label])
    }
}
