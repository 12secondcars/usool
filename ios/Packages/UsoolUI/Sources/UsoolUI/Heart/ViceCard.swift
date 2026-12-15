import SwiftUI
import UsoolDesign

/// One destructive vice on the Heart screen: its name (with the Arabic term in Latin letters when it has one), a
/// description, and its remedy on a green tint panel. Every word is an input, from the content, the remedy's heading
/// ("Remedy:") and its text included; the view has no copy of its own and fetches nothing.
///
/// It is a row, not a card: the prototype lists the vices as rows of one bordered container with a rule between them,
/// so this draws the row only, with its own 12 pt above and below, and `BorderedList` draws the container and the
/// rules. The panel's heading is bold and the text follows it on the same wrapping paragraph, as in the prototype; the
/// words "Remedy:" say what the panel is, so the green tint is never the only signal.
///
/// VoiceOver: three stops. The name is a heading (the name, a comma, the term); then the description; then the remedy,
/// "Remedy: ...". Nothing here is tappable.
public struct ViceCard: View {
    static var verticalPadding: CGFloat { UsoolSpace.scale[6] }
    static var spacing: CGFloat { UsoolSpace.scale[3] }
    static var remedyPadding: (vertical: CGFloat, horizontal: CGFloat) { (UsoolSpace.scale[4], UsoolSpace.scale[5]) }
    static var remedyRadius: CGFloat { UsoolRadius.s }

    private let name: String
    private let gloss: String?
    private let descriptionText: String
    private let remedyHeading: String
    private let remedy: String

    /// - Parameters:
    ///   - name: the vice's name.
    ///   - gloss: the Arabic term for it in Latin letters, when the content has one.
    ///   - description: the content's text.
    ///   - remedyHeading: the remedy's heading as the content has it (`PreviewSamples.firstVice.remedyHeading`).
    ///   - remedy: the remedy's text.
    public init(name: String, gloss: String? = nil, description: String, remedyHeading: String, remedy: String) {
        self.name = name
        self.gloss = gloss
        self.descriptionText = description
        self.remedyHeading = remedyHeading
        self.remedy = remedy
    }

    /// The remedy as one paragraph with a bold heading, in the lesson-text markup the content itself uses.
    static func remedySource(heading: String, remedy: String) -> String { "**\(heading)** \(remedy)" }

    private var remedyPanel: some View {
        RichText(
            Self.remedySource(heading: remedyHeading, remedy: remedy), style: .caption, color: UsoolColor.Green.s900
        )
        .padding(.vertical, Self.remedyPadding.vertical)
        .padding(.horizontal, Self.remedyPadding.horizontal)
        .background(
            RoundedRectangle(cornerRadius: Self.remedyRadius, style: .continuous).fill(UsoolColor.Surface.greenTint)
        )
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            HeartEntryTitle(name: name, gloss: gloss)
            RichText(descriptionText, style: .bodyXS)
            remedyPanel
        }
        .padding(.vertical, Self.verticalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
private func viceRow(_ vice: PreviewVice) -> ViceCard {
    ViceCard(
        name: vice.name, gloss: vice.gloss, description: vice.description, remedyHeading: vice.remedyHeading,
        remedy: vice.remedy
    )
}

#Preview("Without a term") {
    BorderedList(inset: BorderedListInset.heart) { viceRow(PreviewSamples.firstVice) }
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("With a term") {
    BorderedList(inset: BorderedListInset.heart) { viceRow(PreviewSamples.secondVice) }
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Two in a list") {
    BorderedList(inset: BorderedListInset.heart) {
        viceRow(PreviewSamples.firstVice)
        viceRow(PreviewSamples.secondVice)
    }
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Longest name") {
    BorderedList(inset: BorderedListInset.heart) { viceRow(PreviewSamples.longestNameVice) }
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView {
        BorderedList(inset: BorderedListInset.heart) { viceRow(PreviewSamples.secondVice) }
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView {
        BorderedList(inset: BorderedListInset.heart) { viceRow(PreviewSamples.longestNameVice) }
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
