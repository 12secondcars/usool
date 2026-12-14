import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("TextArea")
struct TextAreaTests {
    private static let label = "Why are you learning this?"
    private static let placeholder = "In your own words. This stays on your phone."
    private static let short = "To pray with my family and understand what I am saying."
    private static let long = String(repeating: "I want to understand my faith step by step. ", count: 12)

    private func face(
        _ text: String = "", focused: Bool = false, enabled: Bool = true
    ) -> some View {
        TextAreaFace(
            label: Self.label, placeholder: Self.placeholder, text: .constant(text),
            isFocused: focused, isEnabled: enabled
        )
        .padding(22)
    }

    private var states: some View {
        VStack(spacing: UsoolSpace.scale[8]) {
            TextAreaFace(
                label: Self.label, placeholder: Self.placeholder, text: .constant(""), isFocused: false, isEnabled: true
            )
            TextAreaFace(
                label: Self.label, placeholder: Self.placeholder, text: .constant(Self.short),
                isFocused: true, isEnabled: true
            )
            TextAreaFace(
                label: Self.label, placeholder: Self.placeholder, text: .constant(Self.long),
                isFocused: false, isEnabled: true
            )
            TextAreaFace(
                label: Self.label, placeholder: Self.placeholder, text: .constant(Self.short),
                isFocused: false, isEnabled: false
            )
        }
        .padding(22)
    }

    // Snapshots

    @Test func emptyWithPlaceholderAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: face(), name: "textarea_empty", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func everyStateAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: states, name: "textarea_states", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func holdsAtAX5() {
        assertSnapshot(of: states, name: "textarea_states", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE])
    }

    // Behaviour

    @Test func theLimitIs500Characters() {
        #expect(TextArea.characterLimit == 500)
    }

    @Test func textOverTheLimitIsCutAtTheLimit() {
        let over = String(repeating: "a", count: 520)
        #expect(TextArea.clamped(over).count == 500)
        #expect(TextArea.clamped(over) == String(over.prefix(500)))
    }

    @Test func textAtOrUnderTheLimitIsKeptAsIs() {
        let exact = String(repeating: "b", count: 500)
        #expect(TextArea.clamped(exact) == exact)
        #expect(TextArea.clamped("") == "")
        #expect(TextArea.clamped(Self.short) == Self.short)
    }

    @Test func theLimitCountsCharactersNotBytes() {
        let accented = String(repeating: "é", count: 501)
        #expect(TextArea.clamped(accented).count == 500)
    }

    @Test func theFieldShowsThreeToFiveLines() {
        #expect(TextArea.lineLimits == 3...5)
    }

    @Test func theViewKeepsNoStateOfItsOwn() {
        // The text lives in the caller's binding: two views on one binding show the same text.
        var stored = "kept by the caller"
        let binding = Binding(get: { stored }, set: { stored = $0 })
        let first = TextArea(label: Self.label, placeholder: Self.placeholder, text: binding)
        let second = TextArea(label: Self.label, placeholder: Self.placeholder, text: binding)
        first.limit()
        stored = String(repeating: "c", count: 600)
        second.limit()
        #expect(stored.count == 500)
    }

    // Accessibility and design

    @Test func theFieldIsAtLeast44PointsTall() {
        #expect(TextArea.minimumHeight >= 44)
    }

    @Test func textMeetsContrastInEveryState() {
        for enabled in [true, false] {
            let fill = TextAreaPalette.fill(isEnabled: enabled)
            #expect(Contrast.ratio(TextAreaPalette.text(isEnabled: enabled), fill) >= 4.5)
            #expect(Contrast.ratio(TextAreaPalette.placeholder, fill) >= 4.5)
        }
    }

    @Test func theBorderIsSubtleAndTheFocusRingUsesTheFocusToken() {
        #expect(TextAreaPalette.border == UsoolColor.Border.default)
        #expect(UsoolColor.Ring.focus == UsoolColor.Brand.blue)
    }
}
