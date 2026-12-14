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

    @Test func pastingMoreThan500CharactersLeavesTheCallersBindingAt500() {
        var stored = ""
        let binding = Binding(get: { stored }, set: { stored = $0 })
        let area = TextArea(
            label: Self.label, accessibilityLabel: Self.label, placeholder: Self.placeholder, text: binding
        )
        stored = String(repeating: "c", count: 600)
        area.limit()
        #expect(stored == String(repeating: "c", count: 500))
    }

    @Test func textWithinTheLimitIsNeverWrittenBack() {
        var writes = 0
        var stored = Self.short
        let binding = Binding(get: { stored }, set: { stored = $0; writes += 1 })
        let area = TextArea(
            label: Self.label, accessibilityLabel: Self.label, placeholder: Self.placeholder, text: binding
        )
        area.limit()
        #expect(writes == 0)
        #expect(stored == Self.short)
    }

    // Layout, measured on the hosted view

    private func realArea(_ text: String, label: String? = nil) -> some View {
        TextArea(
            label: label, accessibilityLabel: Self.label, placeholder: Self.placeholder, text: .constant(text)
        )
    }

    private func lines(_ count: Int) -> String {
        (1...count).map { "Line \($0)" }.joined(separator: "\n")
    }

    @Test func theBoxStartsAtItsLabelsLeadingEdgeAndFillsTheWidth() {
        for focused in [false, true] {
            let reported = Reported<[TextAreaPart: CGRect]>([:])
            let view = TextAreaFace(
                label: Self.label, placeholder: Self.placeholder, text: .constant(""),
                isFocused: focused, isEnabled: true
            )
            .onPreferenceChange(TextAreaFramesKey.self) { reported.value = $0 }
            let renderer = ImageRenderer(content: view.frame(width: 375))
            _ = renderer.uiImage
            let label = reported.value[.label]
            let box = reported.value[.box]
            #expect(label != nil && box != nil)
            #expect(box?.minX == label?.minX, "focused \(focused)")
            #expect(box?.minX == 0)
            #expect(box?.width == 375)
        }
    }

    @Test func theFieldIsAtLeast44PointsTallAtEveryTextSize() {
        for size in [SnapshotTextSize.standard, .ax3, .ax5] {
            #expect(fittedSize(of: realArea(""), textSize: size).height >= 44)
        }
    }

    @Test func theFieldShowsAtLeastThreeAndAtMostFiveLines() {
        let one = fittedSize(of: realArea(lines(1))).height
        let three = fittedSize(of: realArea(lines(3))).height
        let four = fittedSize(of: realArea(lines(4))).height
        let five = fittedSize(of: realArea(lines(5))).height
        let nine = fittedSize(of: realArea(lines(9))).height
        #expect(abs(one - three) <= 1, "one line still reserves three")
        #expect(four > three && five > four, "it grows a line at a time")
        #expect(abs(nine - five) <= 1, "it stops growing at five lines")
    }

    // The snapshot stand-in must not drift from the real field.
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func theStandInIsTheSameHeightAsTheRealField(size: SnapshotTextSize) {
        let wrapped = String(repeating: "I want to understand my faith step by step. ", count: 12)
        for text in ["", Self.short, lines(6), wrapped] {
            let real = fittedSize(of: realArea(text, label: Self.label), textSize: size).height
            let stand = fittedSize(
                of: TextAreaFace(
                    label: Self.label, placeholder: Self.placeholder, text: .constant(text),
                    isFocused: false, isEnabled: true
                ),
                textSize: size
            ).height
            #expect(abs(real - stand) <= 1, "\(text.count) characters at \(size): real \(real), stand-in \(stand)")
        }
    }

    // Accessibility and design

    @Test func textMeetsContrastInEveryState() {
        for enabled in [true, false] {
            let fill = TextAreaPalette.fill(isEnabled: enabled)
            #expect(Contrast.ratio(TextAreaPalette.text(isEnabled: enabled), fill) >= 4.5)
            #expect(Contrast.ratio(TextAreaPalette.placeholder, fill) >= 4.5)
        }
    }

    @Test func theBorderIsTheDefaultBorderToken() {
        #expect(TextAreaPalette.border == UsoolColor.Border.default)
    }

    @Test func theFocusRingIsTheFocusToken() {
        #expect(FocusRing<RoundedRectangle>.color == UsoolColor.Ring.focus)
    }

    @Test func theBoxFillIsTheCardSurface() {
        #expect(TextAreaPalette.fill(isEnabled: true) == UsoolColor.Surface.card)
        #expect(TextAreaPalette.fill(isEnabled: false) == UsoolColor.Surface.muted)
    }
}
