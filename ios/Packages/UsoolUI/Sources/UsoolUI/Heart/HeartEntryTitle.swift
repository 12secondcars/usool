import SwiftUI
import UsoolDesign

/// The name of a vice or a virtue, and the Arabic term for it in Latin letters when the content has one ("Resentful
/// envy · hasad"): the name in the row's title style, the term smaller and muted after a dot, on one wrapping line.
///
/// VoiceOver: one element, a heading (so the rotor can jump from entry to entry), "Resentful envy, hasad": the term is
/// read after the name with a pause, not as "dot".
struct HeartEntryTitle: View {
    let name: String
    let gloss: String?

    /// What VoiceOver says: the name, then the term when there is one.
    static func spokenLabel(name: String, gloss: String?) -> String {
        gloss.map { "\(name), \($0)" } ?? name
    }

    /// The term after its dot. The space before the dot is a no-break space, so the dot stays on the name's line and a
    /// line never starts with it.
    static func glossText(_ gloss: String) -> String { "\u{00A0}· \(gloss)" }

    @ViewBuilder private var title: some View {
        if let gloss {
            TwoStyleTitle(
                first: .init(text: name, style: .bodyL, weight: .extrabold, color: UsoolColor.Text.primary),
                second: .init(
                    text: Self.glossText(gloss), style: .caption, weight: .semibold, color: UsoolColor.Text.muted
                )
            )
        } else {
            UsoolText(verbatim: name, style: .bodyL, weight: .extrabold)
        }
    }

    var body: some View {
        title
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: Self.spokenLabel(name: name, gloss: gloss)))
            .accessibilityAddTraits(.isHeader)
            .accessibilityHeading(.h3)
    }
}
