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
    /// Wraps to four lines at 375 pt and the default text size (checked by `theFourLineParagraphIsFourLines`).
    private static let fourLines = "I came to Islam slowly, and I want to learn how to pray, what to say and why we "
        + "do it, so that I can pray with my family and feel at home with them at the mosque on Fridays."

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
        let area = TextArea(label: Self.label, placeholder: Self.placeholder, text: binding)
        stored = String(repeating: "c", count: 600)
        area.limit()
        #expect(stored == String(repeating: "c", count: 500))
    }

    @Test func textWithinTheLimitIsNeverWrittenBack() {
        var writes = 0
        var stored = Self.short
        let binding = Binding(get: { stored }, set: { stored = $0; writes += 1 })
        let area = TextArea(label: Self.label, placeholder: Self.placeholder, text: binding)
        area.limit()
        #expect(writes == 0)
        #expect(stored == Self.short)
    }

    // A visible label and the spoken name cannot differ (WCAG 2.5.3 Label in Name): there is one string for both.
    @Test func aVisibleLabelIsAlsoTheAccessibilityLabel() {
        let area = TextArea(label: Self.label, placeholder: Self.placeholder, text: .constant(""))
        #expect(area.visibleLabel == Self.label)
        #expect(area.spokenLabel == Self.label)
        #expect(area.visibleLabel == area.spokenLabel)
    }

    @Test func theAccessibilityOnlyInitShowsNoLabel() {
        let area = TextArea(accessibilityLabel: Self.label, placeholder: Self.placeholder, text: .constant(""))
        #expect(area.visibleLabel == nil)
        #expect(area.spokenLabel == Self.label)
    }

    // Layout, measured on the hosted view

    private func realArea(_ text: String) -> some View {
        TextArea(label: Self.label, placeholder: Self.placeholder, text: .constant(text))
    }

    private func labelessArea(_ text: String) -> some View {
        TextArea(accessibilityLabel: Self.label, placeholder: Self.placeholder, text: .constant(text))
    }

    private func lines(_ count: Int) -> String {
        (1...count).map { "Line \($0)" }.joined(separator: "\n")
    }

    @Test func theVisibleLabelTakesRoomAboveTheBoxAndTheOtherInitTakesNone() {
        let withLabel = fittedSize(of: realArea("")).height
        let without = fittedSize(of: labelessArea("")).height
        #expect(withLabel > without + 10, "with \(withLabel), without \(without)")
    }

    private struct InkColumns {
        let label: Int
        let box: Int
        let boxEnd: Int
        let pixelWidth: Int
    }

    /// The first column that holds ink, for the label (first band of rows) and the box (second band).
    private func inkColumns(of view: some View) throws -> InkColumns {
        let drawn = try #require(RenderedPixels(of: view, device: .iPhoneSE))
        let canvas = RenderedPixels.Colour(UsoolColor.Surface.canvas)
        let bands = drawn.inkBands(against: canvas)
        try #require(bands.count == 2, "expected a label band and a box band, found \(bands.count)")
        let columns = drawn.firstInkColumns(against: canvas)
        let label = try #require(bands[0].compactMap { columns[$0] }.min())
        let box = try #require(bands[1].compactMap { columns[$0] }.min())
        let boxEnd = try #require(
            bands[1].compactMap { row in
                (0..<drawn.pixels.width).last { drawn.isInk(column: $0, row: row, against: canvas) }
            }.max()
        )
        return InkColumns(label: label, box: box, boxEnd: boxEnd, pixelWidth: drawn.pixels.width)
    }

    @Test(arguments: [false, true])
    func theBoxStartsAtItsLabelsLeadingEdgeAndFillsTheWidth(focused: Bool) throws {
        let face = TextAreaFace(
            label: Self.label, placeholder: Self.placeholder, text: .constant(""), isFocused: focused, isEnabled: true
        )
        let found = try inkColumns(of: face)
        // The box's border is the first ink column; the label's first ink is that same column (the glyph's own
        // side bearing may leave at most one device pixel).
        #expect(found.box == 0, "focused \(focused)")
        #expect(abs(found.label - found.box) <= 1, "label starts at column \(found.label), box at \(found.box)")
        #expect(found.boxEnd == found.pixelWidth - 1, "the box ends at column \(found.boxEnd) of \(found.pixelWidth)")
    }

    // Positive control: a label pushed 8 pt in is told apart from the box by the same scan.
    @Test func theScanSeesALabelThatIsNotFlushWithItsBox() throws {
        let misaligned = VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: Self.label, style: .bodyS, weight: .bold).padding(.leading, 8)
            RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.card)
                .frame(height: 80)
        }
        let found = try inkColumns(of: misaligned)
        #expect(found.label - found.box >= 20, "label \(found.label), box \(found.box)")
    }

    @Test func theFieldIsAtLeast44PointsTallAtEveryTextSize() {
        for size in [SnapshotTextSize.standard, .ax3, .ax5] {
            #expect(fittedSize(of: labelessArea(""), textSize: size).height >= 44)
        }
    }

    @Test func theFieldShowsAtLeastThreeAndAtMostFiveLines() {
        let one = fittedSize(of: labelessArea(lines(1))).height
        let three = fittedSize(of: labelessArea(lines(3))).height
        let four = fittedSize(of: labelessArea(lines(4))).height
        let five = fittedSize(of: labelessArea(lines(5))).height
        let nine = fittedSize(of: labelessArea(lines(9))).height
        #expect(abs(one - three) <= 1, "one line still reserves three")
        #expect(four > three && five > four, "it grows a line at a time")
        #expect(abs(nine - five) <= 1, "it stops growing at five lines")
    }

    @Test func theFourLineParagraphIsFourLines() {
        let paragraph = fittedSize(of: labelessArea(Self.fourLines)).height
        let four = fittedSize(of: labelessArea(lines(4))).height
        let three = fittedSize(of: labelessArea(lines(3))).height
        #expect(abs(paragraph - four) <= 1, "paragraph \(paragraph), four lines \(four), three lines \(three)")
        #expect(paragraph > three)
    }

    // The snapshot stand-in must not drift from the real field. A wrapped paragraph is in the set so that a
    // difference in wrap width between the two shows as a difference in height.
    @Test(arguments: [SnapshotTextSize.standard, .ax3])
    func theStandInIsTheSameHeightAsTheRealField(size: SnapshotTextSize) {
        for text in ["", Self.short, lines(6), Self.fourLines, Self.long] {
            let real = fittedSize(of: realArea(text), textSize: size).height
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

    // The box is drawn in the card surface with the default border, and greys out when disabled.
    @Test func theBoxIsDrawnWithTheCardSurfaceAndTheDefaultBorder() throws {
        let canvas = RenderedPixels.Colour(UsoolColor.Surface.canvas)
        for enabled in [true, false] {
            let drawn = try #require(
                RenderedPixels(
                    of: TextAreaFace(
                        label: Self.label, placeholder: Self.placeholder, text: .constant(""),
                        isFocused: false, isEnabled: enabled
                    ),
                    device: .iPhoneSE
                )
            )
            let box = try #require(drawn.inkBands(against: canvas).last)
            let middle = (box.lowerBound + box.upperBound) / 2
            let fill = drawn.colour(column: 60, row: middle)
            let border = drawn.colour(column: 1, row: middle)
            let expectedFill = enabled ? UsoolColor.Surface.card : UsoolColor.Surface.muted
            #expect(fill.distance(to: .init(expectedFill)) <= 2, "fill \(fill), enabled \(enabled)")
            #expect(border.distance(to: .init(UsoolColor.Border.default)) <= 2, "border \(border), enabled \(enabled)")
        }
    }
}
