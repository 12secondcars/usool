import SwiftUI
import UsoolDesign

/// The Arabic, transliteration and English lines on the canvas panel inside a phrase or Quran card. When the
/// Arabic is hidden ("Show Arabic" is off) the panel opens with a reveal link in its place.
///
/// The panel draws exactly the parts it is given, top to bottom, which is also the order VoiceOver reads:
/// Arabic (spoken in the Arabic voice), transliteration, English.
///
/// `layout` has two variants of the same parts. `.stacked` is the lesson card's: the lines one under the other on the
/// canvas. `.compact` is the Heart screen's (`Heart.dc.html` lines 35 to 37): a green tint panel with the Arabic at
/// the leading side and, beside it, a column of the transliteration (bold, upright) over the meaning. From the
/// accessibility text sizes, and at any size where the column beside the Arabic would be narrower than its widest
/// word, the compact row becomes one column, in the same order, because the text needs the width.
struct ArabicPanel: View {
    enum Part: Equatable {
        case arabic, revealLink, transliteration, english
    }

    enum Layout: Equatable {
        case stacked, compact
    }

    /// The compact panel's metrics, from the frame's 14 radius, 10 and 14 padding, 12 gap and 1 pt column gap, each
    /// as the nearest token (docs/11 lists the differences).
    static var compactRadius: CGFloat { UsoolRadius.m }
    static var compactPadding: (vertical: CGFloat, horizontal: CGFloat) { (UsoolSpace.scale[5], UsoolSpace.scale[7]) }
    static var compactGap: CGFloat { UsoolSpace.scale[6] }
    static var compactTextGap: CGFloat { UsoolSpace.scale[1] }
    /// The gap between the Arabic and the text when the compact row has stacked into one column.
    static var stackedGap: CGFloat { UsoolSpace.scale[4] }

    /// The compact row stacks from the accessibility sizes (03 section 8), and sooner where the text would not fit
    /// (`CompactPhraseLayout`).
    static func stacksCompact(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    let parts: [Part]
    let arabic: String
    let transliteration: String?
    let english: String
    let arabicStyle: UsoolFont.ArabicStyle
    var layout: Layout = .stacked
    let onReveal: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The parts for the given content and visibility, in reading order.
    static func parts(hasTransliteration: Bool, isArabicVisible: Bool) -> [Part] {
        [isArabicVisible ? .arabic : .revealLink] + (hasTransliteration ? [.transliteration] : []) + [.english]
    }

    @ViewBuilder private func view(of part: Part) -> some View {
        switch part {
        case .arabic:
            ArabicText(arabic, style: arabicStyle, color: UsoolColor.Green.s700)
        case .revealLink:
            InlineLinkButton(title: String(localized: "Show Arabic", bundle: .module), action: onReveal)
        case .transliteration:
            if layout == .compact {
                UsoolText(verbatim: transliteration ?? "", style: .caption, weight: .bold, color: UsoolColor.Green.s900)
            } else {
                UsoolText(
                    verbatim: transliteration ?? "", style: .bodyXS, weight: .semibold,
                    color: UsoolColor.Green.s900, italic: true, lineHeight: .declared
                )
            }
        case .english:
            if layout == .compact {
                UsoolText(verbatim: english, style: .micro, weight: .regular, color: UsoolColor.Text.secondary)
            } else {
                UsoolText(verbatim: english, style: .bodyXS, color: UsoolColor.Text.secondary, lineHeight: .declared)
            }
        }
    }

    private var stackedBody: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            ForEach(parts, id: \.self) { part in view(of: part) }
        }
        .padding(.horizontal, UsoolSpace.scale[7])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.canvas))
    }

    /// The Arabic, or the link that reveals it, which opens the row (and the column when it stacks). One view in the
    /// layout whichever of the two it is, and read first (`arabicSortPriority`).
    private var arabicSlot: some View {
        VStack(alignment: .leading, spacing: 0) {
            if parts.contains(.arabic) { view(of: .arabic) }
            if parts.contains(.revealLink) { view(of: .revealLink) }
        }
        .accessibilitySortPriority(Self.arabicSortPriority)
    }

    /// The transliteration over the meaning, 1 pt apart in the frame.
    private var textColumn: some View {
        VStack(alignment: .leading, spacing: Self.compactTextGap) {
            if parts.contains(.transliteration) { view(of: .transliteration) }
            if parts.contains(.english) { view(of: .english) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The Arabic reads before the text column wherever the column is the taller of the two (VoiceOver reads a row
    /// top to bottom, and a taller column would otherwise come first). Higher reads first, within the panel only.
    static var arabicSortPriority: Double { 1 }

    /// Every word of the text column on a line of its own, in the style it is drawn in, hidden: the layout reads its
    /// width (the widest word) as the narrowest the column can be without breaking a word. Text offered no width
    /// does not report its longest word, it breaks inside words, so the words are measured as they are.
    private var widestWordProbe: some View {
        VStack(alignment: .leading, spacing: 0) {
            if parts.contains(.transliteration) {
                ForEach(Array(Self.words(in: transliteration ?? "").enumerated()), id: \.offset) { _, word in
                    UsoolText(verbatim: word, style: .caption, weight: .bold)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            if parts.contains(.english) {
                ForEach(Array(Self.words(in: english).enumerated()), id: \.offset) { _, word in
                    UsoolText(verbatim: word, style: .micro, weight: .regular)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
        }
        .hidden()
        .accessibilityHidden(true)
    }

    /// The pieces of a line, split where a line may break: at an ordinary space (U+0020), or just after a hyphen
    /// ("well-known" is "well-" and "known"). A no-break space (U+00A0) joins the words either side of it, as it does
    /// in the text, so the probe measures them as one. The test kit's `WordFit.pieces` is this function.
    /// Two limits: iOS does not break after a hyphen that starts a word, or before a digit, but this rule splits there.
    /// No current content has either.
    static func words(in text: String) -> [String] {
        text.split(separator: "\u{0020}").flatMap { word -> [String] in
            var parts: [String] = []
            var current = ""
            for character in word {
                current.append(character)
                if character == "-" {
                    parts.append(current)
                    current = ""
                }
            }
            if !current.isEmpty { parts.append(current) }
            return parts
        }
    }

    private var compactContent: some View {
        CompactPhraseLayout(
            forcesStack: Self.stacksCompact(for: dynamicTypeSize), gap: Self.compactGap, stackedGap: Self.stackedGap
        ) {
            arabicSlot
            textColumn
            widestWordProbe
        }
        .accessibilityElement(children: .contain)
    }

    private var compactBody: some View {
        compactContent
            .padding(.horizontal, Self.compactPadding.horizontal)
            .padding(.vertical, Self.compactPadding.vertical)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Self.compactRadius, style: .continuous)
                    .fill(UsoolColor.Surface.greenTint)
            )
    }

    var body: some View {
        switch layout {
        case .stacked: stackedBody
        case .compact: compactBody
        }
    }
}

/// The compact panel's row: the Arabic at the leading side on one line and, beside it, the text column; or, when the
/// column would not have room for its widest word, the two one under the other (the Arabic, then the text), each
/// given the whole width.
///
/// The Arabic keeps its own width on one line, so how much room the text gets is what is left. A word wider than that
/// would break in the middle ("quwwata" into "quwwat" and "a"), so the row stacks first: the rule is that the column
/// is never narrower than the widest word it holds, which the layout reads from a third, hidden subview that sets each
/// word on a line of its own. `forcesStack` is the accessibility sizes' rule, where the text always needs the width.
///
/// It takes exactly three subviews: the Arabic (or the reveal link), the text column, and the hidden words.
struct CompactPhraseLayout: Layout {
    let forcesStack: Bool
    let gap: CGFloat
    let stackedGap: CGFloat

    /// Whether the row stacks: forced, or the Arabic and the gap leave the column less than its narrowest width.
    static func stacks(forced: Bool, room: CGFloat?, arabic: CGFloat, gap: CGFloat, minimumColumn: CGFloat) -> Bool {
        if forced { return true }
        guard let room else { return false }
        return arabic + gap + minimumColumn > room
    }

    private struct Measures {
        let arabic: CGSize
        let minimumColumn: CGFloat
    }

    private func measures(_ subviews: Subviews) -> Measures {
        Measures(
            arabic: subviews[0].sizeThatFits(.unspecified), minimumColumn: subviews[2].sizeThatFits(.unspecified).width
        )
    }

    private func room(_ proposal: ProposedViewSize) -> CGFloat? {
        proposal.width.flatMap { $0.isFinite ? $0 : nil }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count == 3 else { return .zero }
        let measured = measures(subviews)
        let room = room(proposal)
        let offer = ProposedViewSize(width: room, height: nil)
        if Self.stacks(
            forced: forcesStack, room: room, arabic: measured.arabic.width, gap: gap,
            minimumColumn: measured.minimumColumn
        ) {
            let arabic = subviews[0].sizeThatFits(offer)
            let text = subviews[1].sizeThatFits(offer)
            return CGSize(
                width: room ?? max(arabic.width, text.width), height: arabic.height + stackedGap + text.height
            )
        }
        let column = subviews[1].sizeThatFits(
            ProposedViewSize(width: room.map { $0 - measured.arabic.width - gap }, height: nil)
        )
        return CGSize(
            width: room ?? measured.arabic.width + gap + column.width,
            height: max(measured.arabic.height, column.height)
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let measured = measures(subviews)
        subviews[2].place(at: bounds.origin, anchor: .topLeading, proposal: .zero)
        if Self.stacks(
            forced: forcesStack, room: bounds.width, arabic: measured.arabic.width, gap: gap,
            minimumColumn: measured.minimumColumn
        ) {
            let offer = ProposedViewSize(width: bounds.width, height: nil)
            let arabic = subviews[0].sizeThatFits(offer)
            subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.minY), anchor: .topLeading, proposal: offer)
            subviews[1].place(
                at: CGPoint(x: bounds.minX, y: bounds.minY + arabic.height + stackedGap), anchor: .topLeading,
                proposal: offer
            )
            return
        }
        let columnWidth = bounds.width - measured.arabic.width - gap
        subviews[0].place(
            at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading,
            proposal: ProposedViewSize(width: measured.arabic.width, height: nil)
        )
        subviews[1].place(
            at: CGPoint(x: bounds.minX + measured.arabic.width + gap, y: bounds.midY), anchor: .leading,
            proposal: ProposedViewSize(width: columnWidth, height: nil)
        )
    }
}

/// One line of a lesson the reader says aloud: Arabic, transliteration, English and where it comes from.
/// Values in, nothing fetched. With `showArabic` false the Arabic is hidden and a "Show Arabic" link reveals it in
/// place (PRD §6.5); the transliteration and English always stay.
public struct PhraseBlock: View {
    /// Top to bottom, which is also the order VoiceOver reads; the source line comes last.
    enum Part: Equatable {
        case arabic, revealLink, transliteration, english, source
    }

    private let arabic: String
    private let transliteration: String
    private let english: String
    private let source: String?
    private let showArabic: Bool
    private let arabicStyle: UsoolFont.ArabicStyle
    @State private var isRevealed: Bool

    /// - Parameters:
    ///   - showArabic: the user's "Show Arabic" setting.
    ///   - startsRevealed: the state a freshly shown block starts in (previews and snapshots).
    public init(
        arabic: String,
        transliteration: String,
        english: String,
        source: String? = nil,
        showArabic: Bool = true,
        arabicStyle: UsoolFont.ArabicStyle = .m,
        startsRevealed: Bool = false
    ) {
        self.arabic = arabic
        self.transliteration = transliteration
        self.english = english
        self.source = source
        self.showArabic = showArabic
        self.arabicStyle = arabicStyle
        _isRevealed = State(initialValue: startsRevealed)
    }

    var isArabicVisible: Bool { showArabic || isRevealed }

    private var panelParts: [ArabicPanel.Part] {
        ArabicPanel.parts(hasTransliteration: true, isArabicVisible: isArabicVisible)
    }

    var parts: [Part] {
        panelParts.map { part in
            switch part {
            case .arabic: .arabic
            case .revealLink: .revealLink
            case .transliteration: .transliteration
            case .english: .english
            }
        } + (source == nil ? [] : [.source])
    }

    public var body: some View {
        Card {
            ArabicPanel(
                parts: panelParts, arabic: arabic, transliteration: transliteration, english: english,
                arabicStyle: arabicStyle, onReveal: { isRevealed = true }
            )
            if let source {
                UsoolText(verbatim: source, style: .micro, weight: .semibold, color: UsoolColor.Text.muted)
            }
        }
    }
}

#if DEBUG
#Preview("Shown") {
    PhraseBlock(
        arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
        english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Arabic hidden") {
    PhraseBlock(
        arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
        english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource, showArabic: false
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Revealed") {
    PhraseBlock(
        arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
        english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource,
        showArabic: false, startsRevealed: true
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Short, no source") {
    PhraseBlock(
        arabic: PreviewSamples.takbir, transliteration: PreviewSamples.takbirTransliteration,
        english: PreviewSamples.takbirEnglish, arabicStyle: .quran
    )
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Shown, AX5") {
    ScrollView {
        PhraseBlock(
            arabic: PreviewSamples.duaArabic, transliteration: PreviewSamples.duaTransliteration,
            english: PreviewSamples.duaEnglish, source: PreviewSamples.duaSource
        )
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
