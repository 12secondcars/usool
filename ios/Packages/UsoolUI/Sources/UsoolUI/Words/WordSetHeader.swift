import SwiftUI
import UsoolDesign

/// The heading of one set of words on the Words screen: the set's name ("Belief"), and at the other end the Arabic
/// dimension it belongs to with the number of words ("Iman · 16 words"). The prototype sets them on one baseline;
/// from the accessibility text sizes the detail goes under the name.
///
/// Values in, nothing fetched. The name and the dimension are display strings from the content; the count is an
/// input, never a literal in the view (counts come from the content pack). The count is shown and spoken with a
/// plural from the String Catalog: "16 words", "1 word".
///
/// VoiceOver: two elements in reading order. The set's name is a heading. Then "Iman, 16 words" (a comma, not the
/// middle dot the eye reads). What VoiceOver says is expected, to be confirmed on a device (H-37).
public struct WordSetHeader: View {
    private let name: String
    private let dimension: String
    private let count: Int
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - name: the set's name, as the content gives it ("Belief").
    ///   - dimension: the Arabic dimension the set belongs to ("Iman"), as the content gives it.
    ///   - count: how many words are in the set, from the content pack.
    public init(name: String, dimension: String, count: Int) {
        self.name = name
        self.dimension = dimension
        self.count = count
    }

    /// "16 words" or "1 word": a String Catalog plural.
    func countText(locale: Locale) -> String {
        String(localized: "\(count) words", bundle: .module, locale: locale)
    }

    /// What the eye reads under the name's baseline: "Iman · 16 words".
    func detailText(locale: Locale) -> String {
        let words = countText(locale: locale)
        return UsoolCatalog.string("WordSetHeader.detail", defaultValue: "\(dimension) · \(words)", locale: locale)
    }

    /// What VoiceOver reads for it: "Iman, 16 words".
    func spokenDetail(locale: Locale) -> String {
        let words = countText(locale: locale)
        return UsoolCatalog.string("WordSetHeader.spokenDetail", defaultValue: "\(dimension), \(words)", locale: locale)
    }

    /// Side by side below the accessibility sizes; one above the other from them.
    static func alwaysStacked(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    private var title: some View {
        UsoolText(verbatim: name, style: .titleS)
            .accessibilityAddTraits(.isHeader)
    }

    private var detail: some View {
        UsoolText(verbatim: detailText(locale: locale), style: .kicker, color: UsoolColor.Gold.s700)
            .accessibilityLabel(Text(verbatim: spokenDetail(locale: locale)))
    }

    public var body: some View {
        if Self.alwaysStacked(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                title
                detail
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: UsoolSpace.scale[6]) {
                title.frame(maxWidth: .infinity, alignment: .leading)
                // The detail keeps its own width on one line; a long name wraps in what is left.
                detail.fixedSize(horizontal: true, vertical: false)
            }
        }
    }
}

#if DEBUG
private func headerPreview(
    name: String = PreviewSamples.wordSetName, dimension: String = PreviewSamples.wordSetDimension,
    count: Int = PreviewSamples.wordSetCount
) -> some View {
    WordSetHeader(name: name, dimension: dimension, count: count)
        .padding(UsoolSpace.scale[10])
        .background(UsoolColor.Surface.canvas)
}

#Preview("Default") { headerPreview() }

#Preview("One word") { headerPreview(count: 1) }

#Preview("AX3") { headerPreview().dynamicTypeSize(.accessibility3) }

#Preview("AX5") { ScrollView { headerPreview() }.dynamicTypeSize(.accessibility5) }

#Preview("French Canadian") { headerPreview().environment(\.locale, Locale(identifier: "fr_CA")) }
#endif
