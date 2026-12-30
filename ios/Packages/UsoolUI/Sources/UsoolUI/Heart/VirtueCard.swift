import SwiftUI
import UsoolDesign

/// One saving virtue on the Heart screen: its name (with the Arabic term in Latin letters when it has one) and a
/// description. Every word is an input, from the content; the view has no copy of its own and fetches nothing.
///
/// It is a row, not a card: the prototype lists the virtues as rows of one bordered container with a rule between
/// them, so this draws the row only, with its own 12 pt above and below, and `BorderedList` draws the container and
/// the rules. The description goes through the lesson-text parser, so the content's `**bold**` runs (as in
/// `PreviewSamples.firstVirtue`) show as bold and the markers never show.
///
/// VoiceOver: two stops. The name is a heading, then the term (the name, a comma, the term); the description is
/// read as printed. Nothing here is tappable.
public struct VirtueCard: View {
    static var verticalPadding: CGFloat { UsoolSpace.scale[6] }
    static var spacing: CGFloat { UsoolSpace.scale[3] }

    private let name: String
    private let gloss: String?
    private let descriptionText: String

    /// - Parameters:
    ///   - name: the virtue's name, for example the content's `name`.
    ///   - gloss: the Arabic term for it in Latin letters, when the content has one.
    ///   - description: the content's text, with its inline `**bold**` markers.
    public init(name: String, gloss: String? = nil, description: String) {
        self.name = name
        self.gloss = gloss
        self.descriptionText = description
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            HeartEntryTitle(name: name, gloss: gloss)
            RichText(descriptionText, style: .bodyXS)
        }
        .padding(.vertical, Self.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
@MainActor private func virtueRow(_ virtue: PreviewVirtue) -> VirtueCard {
    VirtueCard(name: virtue.name, gloss: virtue.gloss, description: virtue.description)
}

#Preview("With a term") {
    BorderedList(inset: BorderedListInset.heart) { virtueRow(PreviewSamples.secondVirtue) }
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Three in a list") {
    BorderedList(inset: BorderedListInset.heart) {
        virtueRow(PreviewSamples.firstVirtue)
        virtueRow(PreviewSamples.secondVirtue)
        virtueRow(PreviewSamples.longestNameVirtue)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Longest description") {
    BorderedList(inset: BorderedListInset.heart) { virtueRow(PreviewSamples.longestVirtue) }
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView {
        BorderedList(inset: BorderedListInset.heart) {
            virtueRow(PreviewSamples.firstVirtue)
            virtueRow(PreviewSamples.longestNameVirtue)
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView {
        BorderedList(inset: BorderedListInset.heart) {
            virtueRow(PreviewSamples.firstVirtue)
            virtueRow(PreviewSamples.longestNameVirtue)
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
