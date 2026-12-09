import SwiftUI
import UsoolDesign

/// "Words from this lesson": a wrapping row of chips, each opening that word's entry in Words. The view only
/// reports which word was chosen; the app decides where it goes (a deep link to that card, not the top of Words).
public struct WordLinks: View {
    public struct Word: Identifiable, Equatable, Sendable {
        public let id: String
        public let transliteration: String
        public let meaning: String

        public init(id: String, transliteration: String, meaning: String) {
            self.id = id
            self.transliteration = transliteration
            self.meaning = meaning
        }

        /// A word with one label and no meaning ("wudu"): the chip shows the label alone.
        public init(id: String, label: String) {
            self.init(id: id, transliteration: label, meaning: "")
        }

        /// What the chip shows, e.g. "islam · surrender", or the bare label when there is no meaning.
        var chipText: String { meaning.isEmpty ? transliteration : "\(transliteration) · \(meaning)" }
        /// What VoiceOver says, without the dot separator.
        var spokenText: String { meaning.isEmpty ? transliteration : "\(transliteration), \(meaning)" }
    }

    static let minimumChipHeight: CGFloat = 44
    static var title: String { String(localized: "Words from this lesson", bundle: .module) }
    static var hint: String { String(localized: "Opens this word in Words", bundle: .module) }

    private let words: [Word]
    private let onSelect: (String) -> Void

    public init(words: [Word], onSelect: @escaping (String) -> Void) {
        self.words = words
        self.onSelect = onSelect
    }

    /// Reports the chosen word's id.
    func select(_ word: Word) {
        onSelect(word.id)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            UsoolText(verbatim: Self.title, style: .caption, weight: .bold)
                .accessibilityAddTraits(.isHeader)
            FlowLayout(spacing: UsoolSpace.scale[4]) {
                ForEach(words) { word in
                    Button { select(word) } label: {
                        UsoolText(
                            verbatim: word.chipText, style: .caption, weight: .semibold, color: UsoolColor.Green.s700
                        )
                        .padding(.horizontal, UsoolSpace.scale[7])
                        .padding(.vertical, UsoolSpace.scale[4])
                        .frame(minHeight: Self.minimumChipHeight)
                        .background(
                            RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
                                .fill(UsoolColor.Surface.greenTint)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressOpacityButtonStyle())
                    .accessibilityLabel(word.spokenText)
                    .accessibilityHint(Self.hint)
                    .accessibilityAddTraits(.isLink)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

#if DEBUG
extension WordLinks.Word {
    static let samples = [
        WordLinks.Word(id: "word.1", transliteration: "islam", meaning: "surrender"),
        WordLinks.Word(id: "word.2", transliteration: "iman", meaning: "faith"),
        WordLinks.Word(id: "word.3", transliteration: "ihsan", meaning: "excellence"),
        WordLinks.Word(id: "word.4", transliteration: "hadith", meaning: "narration"),
    ]
}

#Preview("Four words") {
    WordLinks(words: WordLinks.Word.samples, onSelect: { _ in })
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("One word") {
    WordLinks(words: [WordLinks.Word.samples[0]], onSelect: { _ in })
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("One label and four meanings") {
    WordLinks(words: [WordLinks.Word(id: "word.5", label: "wudu")] + WordLinks.Word.samples, onSelect: { _ in })
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("Four words, AX3") {
    ScrollView {
        WordLinks(words: WordLinks.Word.samples, onSelect: { _ in }).padding(22)
    }
    .background(UsoolColor.Brand.white)
    .dynamicTypeSize(.accessibility3)
}
#endif
