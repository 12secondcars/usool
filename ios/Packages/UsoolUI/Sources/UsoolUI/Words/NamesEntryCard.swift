import SwiftUI
import UsoolDesign

/// The black card at the top of the Words screen that opens the 99 Names: the Name of God in Arabic in gold, the title
/// (`PreviewSamples.namesEntryTitle`), a line under it, and a chevron. The whole card is one button with a closure.
/// Every string is passed in (the Arabic from the content, the title from the content, the line from the caller); the
/// view has no copy of its own.
///
/// Pressed dims to 0.82 (03 §6), the focus ring is the system one drawn by `usoolFocusRing`, and the card is never
/// under 44 pt tall.
///
/// VoiceOver reads one button: the Arabic in the Arabic voice, the title, then the line. The chevron is decoration and
/// hidden. Voice Control and Full Keyboard Access say the title. What VoiceOver says is expected, to be confirmed on a
/// device (H-37).
public struct NamesEntryCard: View {
    private let arabic: String
    private let title: String
    private let caption: String
    private let onOpen: () -> Void

    /// - Parameters:
    ///   - arabic: the Name of God in Arabic, from the content. Passed to `ArabicText` untouched.
    ///   - title: the title of the Names page, from the content.
    ///   - caption: the line under the title.
    ///   - onOpen: opens the list of the 99 Names.
    public init(arabic: String, title: String, caption: String, onOpen: @escaping () -> Void) {
        self.arabic = arabic
        self.title = title
        self.caption = caption
        self.onOpen = onOpen
    }

    func trigger() { onOpen() }

    public var body: some View {
        Button {
            trigger()
        } label: {
            NamesEntryCardContent(arabic: arabic, title: title, caption: caption)
        }
        .buttonStyle(NamesEntryCardStyle())
        // Voice Control and Full Keyboard Access say what the button shows.
        .accessibilityInputLabels([title])
    }
}

/// The card as it is drawn, without the button's pressed state.
struct NamesEntryCardContent: View {
    let arabic: String
    let title: String
    let caption: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The card is never under 44 pt tall.
    static var minimumHeight: CGFloat { 44 }
    static var cornerRadius: CGFloat { CardVariant.standard.cornerRadius }

    /// The Arabic goes above the text from the accessibility sizes, where the text needs the width.
    static func stacksArabic(for size: DynamicTypeSize) -> Bool { size.isAccessibilitySize }

    private var texts: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[1]) {
            UsoolText(verbatim: title, style: .bodyL, weight: .extrabold, color: UsoolColor.Text.onDark)
            UsoolText(verbatim: caption, style: .captionS, weight: .regular, color: UsoolColor.Text.onDarkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(UsoolFont.font(.headline, weight: .bold))
            .foregroundStyle(UsoolColor.Text.onDark)
            .accessibilityHidden(true)
    }

    private var arabicText: some View {
        ArabicText(arabic, style: .quran, color: UsoolColor.Brand.gold).fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder private var row: some View {
        if Self.stacksArabic(for: dynamicTypeSize) {
            // The chevron goes under the text, so the text has the whole width and no word breaks.
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                arabicText
                texts
                chevron.frame(maxWidth: .infinity, alignment: .trailing)
            }
        } else {
            HStack(alignment: .center, spacing: UsoolSpace.scale[7]) {
                arabicText
                texts
                chevron
            }
        }
    }

    var body: some View {
        row
            .padding(UsoolSpace.scale[8])
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous).fill(UsoolColor.Brand.black)
            )
    }
}

/// The card's chrome for a state: pressed dims it to 0.82, and the focus ring is drawn around it. The button style
/// builds this with the real pressed state; previews and snapshots build it with a fixed one.
struct NamesEntryCardChrome<Content: View>: View {
    let isPressed: Bool
    @ViewBuilder let content: Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NamesEntryCardContent.cornerRadius, style: .continuous)
        content
            .contentShape(shape)
            .usoolFocusRing(shape)
            .opacity(isPressed ? UsoolMotion.pressOpacity : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: UsoolMotion.fast), value: isPressed)
    }
}

/// A `ButtonStyle`, so the label is the whole tappable area.
struct NamesEntryCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        NamesEntryCardChrome(isPressed: configuration.isPressed) { configuration.label }
    }
}

#if DEBUG
@MainActor private func entryPreview(isPressed: Bool = false) -> some View {
    NamesEntryCardChrome(isPressed: isPressed) {
        NamesEntryCardContent(
            arabic: PreviewSamples.namesEntryArabic, title: PreviewSamples.namesEntryTitle,
            caption: PreviewSamples.namesEntryCaption
        )
    }
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Default") {
    NamesEntryCard(
        arabic: PreviewSamples.namesEntryArabic, title: PreviewSamples.namesEntryTitle,
        caption: PreviewSamples.namesEntryCaption, onOpen: {}
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") { entryPreview(isPressed: true) }

#Preview("AX3") {
    ScrollView { entryPreview() }.dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView { entryPreview() }.dynamicTypeSize(.accessibility5)
}
#endif
