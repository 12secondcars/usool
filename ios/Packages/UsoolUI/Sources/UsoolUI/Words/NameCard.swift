import SwiftUI
import UsoolDesign

/// One row of the list of the 99 Names: its number in a green badge, the transliteration with the Arabic at the
/// trailing end, the English, and the meaning. The component is the row only. The list of 99, and the laziness that
/// keeps it cheap to scroll, belong to the screen (G3): this view has no `GeometryReader`, measures nothing per row,
/// and does the same work whatever its position. The number is an input (the row does not know where it is).
///
/// Values in, nothing fetched; every string is passed in from the content. The Arabic goes through `ArabicText`.
///
/// VoiceOver reads one element, in the order the row shows: "Name 1", the transliteration, the Arabic in the Arabic
/// voice, the English, then the meaning. What VoiceOver says is expected, to be confirmed on a device (H-37).
public struct NameCard: View {
    private let number: Int
    private let transliteration: String
    private let arabic: String
    private let english: String
    private let meaning: String
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption) private var badgeSize = NameCardMetrics.badgeSize

    /// - Parameters:
    ///   - number: the Name's number, 1 to 99, from the content.
    ///   - transliteration: the Name in Latin letters, from the content.
    ///   - arabic: the Name in Arabic script, from the content. Passed to `ArabicText` untouched.
    ///   - english: the Name's English, from the content.
    ///   - meaning: the meaning, from the content.
    public init(number: Int, transliteration: String, arabic: String, english: String, meaning: String) {
        self.number = number
        self.transliteration = transliteration
        self.arabic = arabic
        self.english = english
        self.meaning = meaning
    }

    /// "Name 1": the number as VoiceOver says it.
    func spokenNumber(locale: Locale) -> String {
        String(localized: "Name \(number)", bundle: .module, locale: locale)
    }

    /// The Arabic goes under the transliteration from the accessibility sizes.
    static func stacksArabic(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    private var badge: some View {
        // A badge, not a disc of fixed size: the number grows with the text and the badge with it, so a number at the
        // largest sizes is never cut.
        UsoolText(
            verbatim: number.formatted(.number.locale(locale)), style: .micro, weight: .extrabold,
            color: UsoolColor.Green.s700, alignment: .center
        )
        .padding(.horizontal, NameCardMetrics.badgePadding)
        .frame(minWidth: badgeSize, minHeight: badgeSize)
        .background(Capsule().fill(UsoolColor.Surface.greenTint))
        .accessibilityLabel(Text(verbatim: spokenNumber(locale: locale)))
    }

    private var transliterationText: some View {
        UsoolText(verbatim: transliteration, style: .bodyL, weight: .extrabold)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var arabicText: some View {
        ArabicText(arabic, style: .s, color: UsoolColor.Green.s700)
    }

    @ViewBuilder private var nameRow: some View {
        if Self.stacksArabic(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
                transliterationText
                arabicText
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: UsoolSpace.scale[4]) {
                transliterationText
                // The Arabic keeps its own width on one line; the transliteration wraps in what is left.
                arabicText.fixedSize(horizontal: true, vertical: false)
            }
        }
    }

    private var column: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            nameRow
            UsoolText(verbatim: english, style: .bodyXS, weight: .bold, color: UsoolColor.Green.s700)
            UsoolText(verbatim: meaning, style: .caption, color: UsoolColor.Text.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The badge beside the text; above it from the accessibility sizes, where the text needs the whole width.
    @ViewBuilder private var layout: some View {
        if Self.stacksArabic(for: dynamicTypeSize) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                badge
                column
            }
        } else {
            HStack(alignment: .top, spacing: UsoolSpace.scale[6]) {
                badge
                column
            }
        }
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: NameCardMetrics.cornerRadius, style: .continuous)
        layout
        .padding(.horizontal, UsoolSpace.scale[7])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(shape.fill(UsoolColor.Surface.card))
        .overlay(shape.strokeBorder(UsoolColor.Border.default, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// Where the row's numbers live, from the prototype's `Names.dc.html`.
enum NameCardMetrics {
    /// The prototype's 30 pt badge; it grows with the text.
    static let badgeSize: CGFloat = 30
    static var badgePadding: CGFloat { UsoolSpace.scale[2] }
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }
}

#if DEBUG
private func namePreview(_ name: PreviewName) -> some View {
    NameCard(
        number: name.number, transliteration: name.transliteration, arabic: name.arabic, english: name.english,
        meaning: name.meaning
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("First") { namePreview(PreviewSamples.firstName) }

#Preview("Third") { namePreview(PreviewSamples.thirdName) }

#Preview("Last, 99") { namePreview(PreviewSamples.lastName) }

#Preview("Longest transliteration") { namePreview(PreviewSamples.longestTransliterationName) }

#Preview("AX3") { ScrollView { namePreview(PreviewSamples.firstName) }.dynamicTypeSize(.accessibility3) }

#Preview("AX5, longest transliteration") {
    ScrollView { namePreview(PreviewSamples.longestTransliterationName) }.dynamicTypeSize(.accessibility5)
}
#endif
