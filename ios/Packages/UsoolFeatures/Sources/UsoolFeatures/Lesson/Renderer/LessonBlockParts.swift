import SwiftUI
import UsoolUI

// Three small pieces that `UsoolUI` has no public component for yet: running text, labelled terms and a tappable
// link row. They are built only from `UsoolUI` primitives and `UsoolDesign` tokens, and every string passes
// through unchanged. When UsoolUI gains public versions these go away (see the G1-45 report).

/// A paragraph of lesson text with inline `**bold**` and `*italic*` (09 §3), nothing else. A marker with no partner
/// stays as typed.
struct LessonProse: View {
    let text: String
    var style: UsoolFont.Style = .body
    var color: Color = UsoolColor.Text.body
    @ScaledMetric private var lineSpacing: CGFloat

    init(_ text: String, style: UsoolFont.Style = .body, color: Color = UsoolColor.Text.body) {
        self.text = text
        self.style = style
        self.color = color
        _lineSpacing = ScaledMetric(wrappedValue: UsoolFont.lineSpacing(style), relativeTo: style.relativeTo)
    }

    struct Run: Equatable {
        let text: String
        let isBold: Bool
        let isItalic: Bool
    }

    static func runs(_ source: String) -> [Run] {
        var result: [Run] = []
        var plain = ""
        var rest = Substring(source)
        func flush() {
            if !plain.isEmpty { result.append(Run(text: plain, isBold: false, isItalic: false)) }
            plain = ""
        }
        scan: while !rest.isEmpty {
            for (marker, isBold) in [("**", true), ("*", false)] where rest.hasPrefix(marker) {
                let body = rest.dropFirst(marker.count)
                if let end = body.range(of: marker), end.lowerBound > body.startIndex {
                    flush()
                    result.append(Run(text: String(body[..<end.lowerBound]), isBold: isBold, isItalic: !isBold))
                    rest = body[end.upperBound...]
                    continue scan
                }
            }
            plain.append(rest.removeFirst())
        }
        flush()
        return result
    }

    static func attributed(_ source: String, style: UsoolFont.Style) -> AttributedString {
        var result = AttributedString()
        for run in runs(source) {
            var part = AttributedString(run.text)
            part.font = UsoolFont.font(style, weight: run.isBold ? .bold : nil, italic: run.isItalic)
            result += part
        }
        return result
    }

    var body: some View {
        Text(Self.attributed(text, style: style))
            .tracking(UsoolFont.ligatureFreeTracking)
            .lineSpacing(lineSpacing)
            .foregroundStyle(color)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A list of labelled terms: the Arabic (when there is one), the term and its gloss, and a sentence of meaning.
struct LessonTerms: View {
    let title: String?
    let items: [BlockPresentation.Term]
    let numbered: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            if let title { SectionHeading(title, level: .subsection) }
            ForEach(items.indices, id: \.self) { index in
                Card {
                    if let arabic = items[index].arabic {
                        ArabicText(arabic, style: .m)
                    }
                    UsoolText(verbatim: heading(index), style: .bodyL, weight: .extrabold)
                    if let text = items[index].text {
                        LessonProse(text, style: .bodyXS)
                    }
                }
            }
        }
    }

    /// "Islam · the body": the term, then its gloss, as the pack gives them. Numbered terms lead with the number.
    private func heading(_ index: Int) -> String {
        let term = items[index]
        let base = term.gloss.map { "\(term.term) · \($0)" } ?? term.term
        return numbered ? "\(index + 1). \(base)" : base
    }
}

/// A "See …" row that sends the reader somewhere else in the app. The label is the pack's own words; where it goes
/// is decided by the lesson screen.
struct LessonLinkRow: View {
    static let minimumHeight: CGFloat = 44

    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: UsoolSpace.scale[4]) {
                UsoolText(verbatim: label, style: .bodyS, weight: .bold, color: UsoolColor.Green.s700)
                Image(systemName: "chevron.right")
                    .foregroundStyle(UsoolColor.Green.s700)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isLink)
    }
}
