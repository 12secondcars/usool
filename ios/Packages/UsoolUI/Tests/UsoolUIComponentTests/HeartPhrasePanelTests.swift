import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

/// G2-43: the Heart state's duʿaʾ panel is the compact variant of the shared phrase panel, drawn as `Heart.dc.html`
/// lines 35 to 37 draw it: a green tint panel, the Arabic beside a column of transliteration and meaning. These tests
/// read the picture (where the tint, the Arabic and the text really are) and the view tree (the reading order).
@MainActor
@Suite("Heart phrase panel")
struct HeartPhrasePanelTests {
    private typealias Samples = PreviewSamples

    private static let origin: CGFloat = 20

    private func panel(
        compact: Bool = true, _ state: PreviewHeartState = Samples.firstState, visible: Bool = true
    ) -> ArabicPanel {
        ArabicPanel(
            parts: ArabicPanel.parts(hasTransliteration: true, isArabicVisible: visible),
            arabic: state.arabic, transliteration: state.transliteration, english: state.english, arabicStyle: .s,
            layout: compact ? .compact : .stacked, onReveal: {}
        )
    }

    private func render(_ view: some View, size: DynamicTypeSize? = nil) throws -> RenderedPixels {
        let drawn = view.padding(Self.origin).environment(\.dynamicTypeSize, size ?? .large)
        return try #require(RenderedPixels(SnapshotRenderer.render(drawn)))
    }

    /// The Arabic's ink (green 700) and the transliteration's ink (green 900), in points, inside the panel.
    private struct Inks { let arabic: CGRect; let text: CGRect; let panel: CGRect }

    private func inks(_ pixels: RenderedPixels) throws -> Inks {
        let tint = try #require(pixels.solidBounds(of: UsoolColor.Surface.greenTint, minimumRun: 20))
        let arabic = try #require(pixels.bounds(of: UsoolColor.Green.s700, in: tint))
        let text = try #require(pixels.bounds(of: UsoolColor.Green.s900, in: tint))
        return Inks(arabic: arabic, text: text, panel: tint)
    }

    // MARK: Tint and shape

    @Test("G2-43 the compact panel is a green tint panel; the stacked panel (positive control) is not")
    func tintFill() throws {
        let compact = try render(panel())
        let tint = try #require(compact.solidBounds(of: UsoolColor.Surface.greenTint, minimumRun: 20))
        #expect(tint.width > 300, "the tint runs the width: \(tint)")
        #expect(compact.has(UsoolColor.Surface.greenTint, left: tint.minX + 3, top: tint.midY))
        let stacked = try render(panel(compact: false))
        #expect(stacked.solidBounds(of: UsoolColor.Surface.greenTint, minimumRun: 20) == nil)
        #expect(!stacked.has(UsoolColor.Surface.greenTint, left: Self.origin + 3, top: Self.origin + 20))
    }

    @Test("G2-43 the corners are rounded with the token nearest to the frame's 14: 12, as the stacked panel's")
    func radius() throws {
        #expect(ArabicPanel.compactRadius == UsoolRadius.m)
        let pixels = try render(panel())
        let tint = try #require(pixels.solidBounds(of: UsoolColor.Surface.greenTint, minimumRun: 20))
        // The picture's own corner of the panel is the canvas, and the middle of the edge is the tint.
        #expect(pixels.has(UsoolColor.Surface.canvas, left: tint.minX + 0.4, top: tint.minY + 0.4))
        #expect(pixels.has(UsoolColor.Surface.canvas, left: tint.maxX - 0.4, top: tint.maxY - 0.4))
        #expect(pixels.has(UsoolColor.Surface.greenTint, left: tint.minX + 0.5, top: tint.midY))
    }

    // MARK: The Arabic beside the text

    @Test("G2-43 at the default size the Arabic is at the leading side and the text beside it, centred on one row")
    func arabicBesideText() throws {
        let pixels = try render(panel())
        let ink = try inks(pixels)
        #expect(ink.arabic.maxX < ink.text.minX, "arabic \(ink.arabic), text \(ink.text)")
        #expect(abs(ink.arabic.midY - ink.text.midY) < 12, "one row: \(ink.arabic.midY) vs \(ink.text.midY)")
        // Leading: the Arabic starts at the panel's 14 pt padding.
        let gap = ink.arabic.minX - ink.panel.minX
        #expect(gap >= 14 - 1 && gap <= 14 + 6, "the Arabic starts \(gap) pt in")
        // Positive control: in the stacked panel the text is under the Arabic, not beside it.
        let stacked = try render(panel(compact: false))
        let stackedInk = try #require(stacked.bounds(of: UsoolColor.Green.s700))
        let stackedText = try #require(stacked.bounds(of: UsoolColor.Green.s900))
        #expect(stackedText.minY >= stackedInk.maxY - 1)
    }

    @Test("G2-43 the panel is 10 pt taller than its content above and below, 14 at the sides, 12 between the parts")
    func paddingAndGap() {
        #expect(ArabicPanel.compactPadding.vertical == UsoolSpace.scale[5])
        #expect(ArabicPanel.compactPadding.vertical == 10)
        #expect(ArabicPanel.compactPadding.horizontal == UsoolSpace.scale[7])
        #expect(ArabicPanel.compactPadding.horizontal == 14)
        #expect(ArabicPanel.compactGap == 12)
        let textSize = DynamicTypeSize.large
        let arabic = LayoutMeasure.size(
            of: ArabicText(Samples.firstState.arabic, style: .s).fixedSize(horizontal: true, vertical: false),
            width: nil, textSize: textSize
        )
        let width: CGFloat = 335
        let column = LayoutMeasure.size(
            of: VStack(alignment: .leading, spacing: ArabicPanel.compactTextGap) {
                UsoolText(verbatim: Samples.firstState.transliteration, style: .caption, weight: .bold)
                UsoolText(verbatim: Samples.firstState.english, style: .micro, weight: .regular)
            },
            width: width - 2 * ArabicPanel.compactPadding.horizontal - arabic.width - ArabicPanel.compactGap,
            textSize: textSize
        )
        let measured = LayoutMeasure.size(of: panel(), width: width, textSize: textSize)
        let expected = max(arabic.height, column.height) + 2 * 10
        #expect(abs(measured.height - expected) < 1, "\(measured.height) vs \(expected)")
    }

    @Test("G2-43 from AX1 the text goes under the Arabic: one column, not a row")
    func stacksFromAccessibilitySizes() throws {
        #expect(!ArabicPanel.stacksCompact(for: .xxxLarge))
        #expect(ArabicPanel.stacksCompact(for: .accessibility1))
        #expect(ArabicPanel.stacksCompact(for: .accessibility5))
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            let pixels = try render(panel(), size: size)
            let ink = try inks(pixels)
            #expect(ink.text.minY >= ink.arabic.maxY - 1, "\(size): arabic \(ink.arabic), text \(ink.text)")
        }
        // Positive control: just below AX1 it is still a row, so the check does tell the two apart.
        let row = try inks(try render(panel(), size: .xxxLarge))
        #expect(row.text.minY < row.arabic.maxY)
    }

    // MARK: Reading order and the reveal

    private func readingOrder(_ view: some View) -> [String] {
        var order: [String] = []
        ViewProbe.walk(view) { node, hidden in
            // Words VoiceOver cannot reach (the layout's hidden width probe) are not part of the reading order.
            guard !hidden else { return }
            if node is ArabicText { order.append("arabic") }
            if let text = node as? UsoolText { order.append(ViewProbe(text).textLeaves.first?.string ?? "?") }
            if node is InlineLinkButton { order.append("reveal") }
        }
        // The link's own title is a text inside it: one stop, not two.
        if let link = order.firstIndex(of: "reveal"), link + 1 < order.count { order.remove(at: link + 1) }
        return order
    }

    @Test("G2-43 the reading order is the Arabic, then the transliteration, then the meaning, as the stacked panel's")
    func readingOrderIsUnchanged() {
        let state = Samples.firstState
        #expect(readingOrder(panel()) == ["arabic", state.transliteration, state.english])
        // The stacked panel's parts are the same, in the same order (it draws them with a ForEach the walk cannot see).
        #expect(panel(compact: false).parts == panel().parts)
        #expect(panel().parts == [.arabic, .transliteration, .english])
        // Positive control: the walk would notice a different order.
        #expect(readingOrder(panel()) != ["arabic", state.english, state.transliteration])
    }

    @Test("G2-43 with the Arabic hidden the reveal link takes its place, ahead of the text, and no Arabic is drawn")
    func hiddenRevealsInPlace() {
        let state = Samples.firstState
        #expect(readingOrder(panel(visible: false)) == ["reveal", state.transliteration, state.english])
        #expect(ArabicReading.given(in: panel(visible: false)).isEmpty)
        #expect(ArabicReading.given(in: panel()).count == 1)
    }

    @Test("G2-43 the compact text is the frame's: 13 pt bold upright transliteration, 12 pt regular meaning")
    func textStyles() throws {
        struct Drawn {
            let string: String
            let style: UsoolFont.Style
            let weight: UsoolFonts.SansWeight?
            let italic: Bool
        }
        var found: [Drawn] = []
        for text in ViewProbe.values(of: UsoolText.self, in: panel()) {
            let fields = Dictionary(uniqueKeysWithValues: Mirror(reflecting: text).children.compactMap { child in
                child.label.map { ($0, child.value) }
            })
            found.append(Drawn(
                string: ViewProbe(text).textLeaves.first?.string ?? "",
                style: fields["style"] as? UsoolFont.Style ?? .body,
                weight: fields["weight"] as? UsoolFonts.SansWeight, italic: fields["italic"] as? Bool ?? true
            ))
        }
        let state = Samples.firstState
        let translit = try #require(found.first { $0.string == state.transliteration })
        #expect(translit.style == .caption && translit.style.size == 13 && translit.weight == .bold)
        #expect(!translit.italic)
        let meaning = try #require(found.first { $0.string == state.english })
        #expect(meaning.style == .micro && meaning.style.size == 12 && meaning.weight == .regular)
    }

    // MARK: The text column is never narrower than its widest word (G2-61)

    /// What the compact panel is drawn from, measured one piece at a time, which is how the expected height below is
    /// worked out without asking the panel.
    private struct Pieces {
        let arabicWidth: CGFloat
        let arabicHeight: CGFloat
        let widestWord: (word: String, width: CGFloat)
    }

    private struct ExpectedPanel {
        let height: CGFloat
        let stacked: Bool
        let column: CGFloat
    }

    private func pieces(of state: PreviewHeartState, textSize: DynamicTypeSize) -> Pieces {
        let arabic = LayoutMeasure.size(
            of: ArabicText(state.arabic, style: .s).fixedSize(horizontal: true, vertical: false),
            width: nil, textSize: textSize
        )
        func words(_ text: String, _ weight: UsoolFonts.SansWeight, _ style: UsoolFont.Style) -> [(String, CGFloat)] {
            WordFit.pieces(text).map { word in
                (word, LayoutMeasure.size(
                    of: UsoolText(verbatim: word, style: style, weight: weight), width: nil, textSize: textSize
                ).width)
            }
        }
        let widest = (words(state.transliteration, .bold, .caption) + words(state.english, .regular, .micro))
            .max { $0.1 < $1.1 } ?? ("", 0)
        return Pieces(arabicWidth: arabic.width, arabicHeight: arabic.height, widestWord: (widest.0, widest.1))
    }

    /// The height of the panel worked out from its pieces: a row when the column beside the Arabic is at least as wide
    /// as its widest word, one column when it is not.
    private func expectedHeight(
        of state: PreviewHeartState, panelWidth: CGFloat, textSize: DynamicTypeSize
    ) -> ExpectedPanel {
        let parts = pieces(of: state, textSize: textSize)
        let inner = panelWidth - 2 * ArabicPanel.compactPadding.horizontal
        let room = inner - parts.arabicWidth - ArabicPanel.compactGap
        let stacked = room < parts.widestWord.width
        func column(_ width: CGFloat) -> CGFloat {
            LayoutMeasure.size(
                of: VStack(alignment: .leading, spacing: ArabicPanel.compactTextGap) {
                    UsoolText(verbatim: state.transliteration, style: .caption, weight: .bold)
                    UsoolText(verbatim: state.english, style: .micro, weight: .regular)
                }, width: width, textSize: textSize
            ).height
        }
        let content: CGFloat
        if stacked {
            let arabic = LayoutMeasure.size(of: ArabicText(state.arabic, style: .s), width: inner, textSize: textSize)
            content = arabic.height + ArabicPanel.stackedGap + column(inner)
        } else {
            content = max(parts.arabicHeight, column(room))
        }
        return ExpectedPanel(
            height: content + 2 * ArabicPanel.compactPadding.vertical, stacked: stacked, column: room
        )
    }

    @Test("G2-61 the longest Arabic at xLarge, xxLarge, xxxLarge on 375 pt: a row only where the column fits its words")
    func columnFitsItsWidestWord() throws {
        let state = Samples.longestArabicState
        // The card on a 375 pt phone, 20 pt from each side, with the standard card's padding.
        let padding = CardMetrics.padding(.standard, compact: false)
        let panelWidth = 375 - 2 * 20 - padding.leading - padding.trailing
        var stackedSizes: [DynamicTypeSize] = []
        for size in [DynamicTypeSize.xLarge, .xxLarge, .xxxLarge] {
            let expected = expectedHeight(of: state, panelWidth: panelWidth, textSize: size)
            let measured = LayoutMeasure.size(of: panel(state), width: panelWidth, textSize: size)
            let shape = expected.stacked ? "a column" : "a row"
            #expect(
                abs(measured.height - expected.height) < 1,
                "\(size): the panel is \(measured.height) pt tall, \(shape) is \(expected.height)"
            )
            let ink = try inks(try render(panel(state).frame(width: panelWidth), size: size))
            if expected.stacked {
                stackedSizes.append(size)
                #expect(ink.text.minY >= ink.arabic.maxY - 1, "\(size): the text goes under the Arabic")
            } else {
                #expect(ink.text.minY < ink.arabic.maxY, "\(size): the text is beside the Arabic")
            }
        }
        // Positive control: on this phone the row really is too narrow at some of these sizes, so the check has
        // something to catch (without the fix the panel stays a row there and its text breaks inside a word).
        #expect(stackedSizes.contains(.xxLarge) && stackedSizes.contains(.xxxLarge), "\(stackedSizes)")
    }

    @Test("G2-71 words are split at an ordinary space only: a no-break space never lets a line break")
    func wordsSplitOnOrdinarySpacesOnly() {
        #expect(ArabicPanel.words(in: "one two  three") == ["one", "two", "three"])
        #expect(ArabicPanel.words(in: "one\u{00A0}two three") == ["one\u{00A0}two", "three"])
        #expect(ArabicPanel.words(in: "") == [])
    }

    @Test("G2-61 the Arabic is given a higher sort priority than anything else in the panel, so it is read first")
    func arabicIsReadFirst() {
        for visible in [true, false] {
            let priorities = ViewProbe(panel(Samples.longestArabicState, visible: visible)).nonEmptyAttachments
                .compactMap(\.sortPriority)
            #expect(priorities == [ArabicPanel.arabicSortPriority], "visible \(visible): \(priorities)")
        }
        #expect(ArabicPanel.arabicSortPriority > 0)
        // The stacked panel reads in order already and sets none.
        #expect(ViewProbe(panel(compact: false)).nonEmptyAttachments.compactMap(\.sortPriority).isEmpty)
    }

    @Test("G2-61 a short Arabic at the same sizes stays a row, so the rule does not stack everything")
    func shortArabicStaysARow() throws {
        let padding = CardMetrics.padding(.standard, compact: false)
        let panelWidth = 375 - 2 * 20 - padding.leading - padding.trailing
        let expected = expectedHeight(of: Samples.firstState, panelWidth: panelWidth, textSize: .xxxLarge)
        #expect(!expected.stacked)
        let ink = try inks(try render(panel(Samples.firstState).frame(width: panelWidth), size: .xxxLarge))
        #expect(ink.text.minY < ink.arabic.maxY)
    }
}

extension HeartPhrasePanelTests {
    @Test("G2-69 the panel splits words by the kit's one rule, WordFit.pieces: a hyphen allows a break too")
    func wordsFollowTheKitRule() {
        #expect(ArabicPanel.words(in: "a well-known one") == ["a", "well-", "known", "one"])
        #expect(ArabicPanel.words(in: "no-break\u{00A0}here-too") == ["no-", "break\u{00A0}here-", "too"])
        let samples = ["", "one two  three", "one\u{00A0}two three", "a well-known one", "x- -y --", "plain", " a b "]
        for text in samples {
            #expect(ArabicPanel.words(in: text) == WordFit.pieces(text), "\(text.debugDescription)")
        }
    }
}
