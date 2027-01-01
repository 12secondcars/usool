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
                if let arabic = items[index].arabic {
                    // The dimension cards of `Lesson.dc.html`: the Arabic in a tile at the left (H-64 (b)).
                    ArabicTermCard(
                        arabic: arabic, name: name(index), gloss: items[index].gloss, text: items[index].text
                    )
                } else {
                    Card {
                        UsoolText(verbatim: heading(index), style: .bodyL, weight: .extrabold)
                        if let text = items[index].text {
                            RichText(text, style: .bodyXS)
                        }
                    }
                }
            }
        }
    }

    /// The term as the pack gives it; numbered terms lead with the number.
    private func name(_ index: Int) -> String {
        numbered ? "\(index + 1). \(items[index].term)" : items[index].term
    }

    /// "Islam · the body": the term, then its gloss, as the pack gives them.
    private func heading(_ index: Int) -> String {
        items[index].gloss.map { "\(name(index)) · \($0)" } ?? name(index)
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
