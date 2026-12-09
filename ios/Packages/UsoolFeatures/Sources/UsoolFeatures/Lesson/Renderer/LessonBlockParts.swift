import SwiftUI
import UsoolUI

// Two small pieces that `UsoolUI` has no public component for yet: labelled terms and a tappable link row. They
// are built only from `UsoolUI` primitives and `UsoolDesign` tokens, and every string passes through unchanged.
// Running text is `UsoolUI.RichText`, so there is one markup parser.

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
                        RichText(text, style: .bodyXS)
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
