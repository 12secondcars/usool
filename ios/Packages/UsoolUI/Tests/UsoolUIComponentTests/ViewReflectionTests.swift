import SwiftUI
import Testing

/// Guards `ViewReflection` against a change in SwiftUI's private type names: it must find what a view with known
/// modifiers applies, and must find nothing on a view with none.
@MainActor
@Suite("ViewReflection")
struct ViewReflectionTests {
    private struct Custom: View {
        var body: some View {
            VStack {
                Button {} label: { Color.clear }
                    .accessibilityLabel(Text(verbatim: "Label"))
                    .accessibilityValue(Text(verbatim: "Value"))
                    .accessibilityHint(Text(verbatim: "Hint"))
                    .accessibilityAddTraits(.isSelected)
                Text(verbatim: "Quiet").accessibilityHidden(true)
                Text(verbatim: "Loud")
                HStack { Text(verbatim: "Inside") }.accessibilityHidden(true)
            }
        }
    }

    @Test func findsLabelValueHintAndTraitsOnAView() {
        let button = ViewReflection.attachments(in: Custom()).first { !$0.labels.isEmpty }
        #expect(button?.labels == ["Label"])
        #expect(button?.values == ["Value"])
        #expect(button?.hints == ["Hint"])
        #expect(button?.has(.isSelected) == true)
        #expect(button?.has(.isHeader) == false)
    }

    @Test func findsHiddenTextAndTextInsideAHiddenAncestor() {
        let texts = ViewReflection.texts(in: Custom())
        #expect(texts.first { $0.string == "Quiet" }?.hiddenFromVoiceOver == true)
        #expect(texts.first { $0.string == "Loud" }?.hiddenFromVoiceOver == false)
        #expect(texts.first { $0.string == "Inside" }?.hiddenFromVoiceOver == true)
    }

    @Test func aViewWithNoModifiersAppliesNothing() {
        let plain = VStack { Text(verbatim: "a"); Button {} label: { Color.clear } }
        let attachments = ViewReflection.attachments(in: plain)
        #expect(attachments.isEmpty)
        #expect(ViewReflection.texts(in: plain).allSatisfy { !$0.hiddenFromVoiceOver })
    }

    @Test func traitBitsAreDistinct() {
        #expect(ViewReflection.bits(of: .isSelected) != 0)
        #expect(ViewReflection.bits(of: .isSelected) != ViewReflection.bits(of: .isHeader))
    }

    /// Positive control for every sort priority assertion: it finds a priority that is set, and none that is not.
    @Test func findsASortPriority() {
        let ranked = Color.clear.accessibilitySortPriority(3)
        #expect(ViewReflection.attachments(in: ranked).compactMap(\.sortPriority) == [3])
        #expect(ViewReflection.attachments(in: Color.clear.accessibilityLabel("x")).compactMap(\.sortPriority).isEmpty)
        let negative = Color.clear.accessibilitySortPriority(-2)
        #expect(ViewReflection.attachments(in: negative).compactMap(\.sortPriority) == [-2])
    }

    /// Positive control for every "is not disabled" assertion: the reader must find a view that IS disabled.
    @Test func findsADisabledView() {
        let disabled = Button {} label: { Color.clear }.disabled(true)
        #expect(ViewReflection.disabledModifiers(in: disabled) == 1)
        #expect(ViewReflection.disabledModifiers(in: Button {} label: { Color.clear }) == 0)
    }
}
