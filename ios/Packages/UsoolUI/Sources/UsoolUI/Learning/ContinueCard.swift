import SwiftUI
import UsoolDesign

/// Today's "Continue" card: kicker, optional Essential tag, lesson title, meta line and a green progress bar. The
/// whole card is one button. Values in, a closure out: the caller owns the text (from the content pack and the String
/// Catalog) and the progress, and decides where the tap goes.
public struct ContinueCard: View {
    static var minimumHeight: CGFloat { 44 }
    /// The card is a standard `Card`; the press and focus shape take their radius from the same variant, so they
    /// cannot drift from what is drawn.
    static var cardVariant: CardVariant { .standard }
    static var cornerRadius: CGFloat { cardVariant.cornerRadius }
    static var traits: AccessibilityTraits { .isButton }

    private let kicker: String
    private let essentialLabel: String?
    private let title: String
    private let meta: String
    private let progress: Double
    private let action: () -> Void

    /// - Parameters:
    ///   - kicker: e.g. "Continue · Stage 3 Worship".
    ///   - essentialLabel: the tag text, or `nil` (or empty) for a lesson that is not essential.
    ///   - progress: 0 to 1 (clamped): how far through the lesson the reader has scrolled.
    public init(
        kicker: String,
        essentialLabel: String?,
        title: String,
        meta: String,
        progress: Double,
        action: @escaping () -> Void
    ) {
        self.kicker = kicker
        self.essentialLabel = essentialLabel
        self.title = title
        self.meta = meta
        self.progress = progress
        self.action = action
    }

    func trigger() { action() }

    /// The tag to show: an empty label is no tag (nothing is drawn or spoken for it).
    static func visibleTag(_ label: String?) -> String? {
        guard let label, !label.isEmpty else { return nil }
        return label
    }

    /// The bar's value in words, read as the button's value ("27 percent").
    var accessibilityProgress: String { ProgressBar(value: progress).accessibilityText }

    /// What VoiceOver says first: kicker, tag, title and meta, separated by pauses.
    var spokenLabel: String {
        [kicker, Self.visibleTag(essentialLabel), title, meta].compactMap { $0 }.joined(separator: ", ")
    }

    public var body: some View {
        Button(action: trigger) {
            ContinueCardContent(
                kicker: kicker, essentialLabel: essentialLabel, title: title, meta: meta, progress: progress
            )
        }
        .buttonStyle(PressableSurfaceStyle(cornerRadius: Self.cornerRadius))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityValue(accessibilityProgress)
        .accessibilityAddTraits(Self.traits)
    }
}

private struct ContinueCardContent: View {
    let kicker: String
    let essentialLabel: String?
    let title: String
    let meta: String
    let progress: Double
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card(ContinueCard.cardVariant) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
                header
                UsoolText(verbatim: title, style: .headline)
                UsoolText(verbatim: meta, style: .caption, color: UsoolColor.Text.muted)
                ProgressBar(value: progress, thickness: .regular)
            }
        }
        .frame(minHeight: ContinueCard.minimumHeight)
    }

    /// The tag sits beside the kicker; at accessibility sizes it drops below so neither is squeezed.
    @ViewBuilder private var header: some View {
        let kickerText = UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Gold.s700)
        let tag = ContinueCard.visibleTag(essentialLabel)
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                kickerText
                if let tag { Tag(verbatim: tag, variant: .essential) }
            }
        } else {
            HStack(alignment: .center, spacing: UsoolSpace.scale[5]) {
                kickerText.frame(maxWidth: .infinity, alignment: .leading)
                if let tag { Tag(verbatim: tag, variant: .essential) }
            }
        }
    }
}

/// A continue card in a fixed state (previews and snapshots).
struct ContinueCardFace: View {
    let kicker: String
    let essentialLabel: String?
    let title: String
    let meta: String
    let progress: Double
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(cornerRadius: ContinueCard.cornerRadius, isPressed: isPressed) {
            ContinueCardContent(
                kicker: kicker, essentialLabel: essentialLabel, title: title, meta: meta, progress: progress
            )
        }
    }
}

#if DEBUG
#Preview("With Essential tag, 27 percent") {
    ContinueCard.sample(progress: 0.27)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("No tag, not started") {
    ContinueCard.sample(essentialLabel: nil, progress: 0)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("No tag, scrolled to the end") {
    ContinueCard.sample(essentialLabel: nil, progress: 1)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Pressed") {
    ContinueCardFace(
        kicker: ContinueCard.sampleKicker, essentialLabel: "Essential", title: ContinueCard.sampleTitle,
        meta: ContinueCard.sampleMeta, progress: 0.27, isPressed: true
    )
    .padding(22)
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView {
        ContinueCard.sample(progress: 0.27).padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}
#endif
