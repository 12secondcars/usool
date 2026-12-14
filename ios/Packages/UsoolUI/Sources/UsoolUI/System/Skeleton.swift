import SwiftUI
import UsoolDesign

/// What a skeleton does and does not do, in one place so the view and the tests read the same values.
///
/// - Hidden from VoiceOver (not labelled "loading"): the redacted shapes carry no information, and the only
///   wording that would fit ("Loading") has no approved key in the app catalog, so a label would be invented copy.
///   The screen that owns the loading state tells people what is loading by being the screen they opened.
/// - Static: Design System 03 defines no shimmer, so nothing animates and Reduce Motion has nothing to stop.
enum SkeletonBehaviour {
    static let hiddenFromVoiceOver = true
    static let allowsHitTesting = false
    static let animates = false

    static func redaction(isLoading: Bool) -> RedactionReasons { isLoading ? .placeholder : [] }
    static func isHidden(isLoading: Bool) -> Bool { isLoading && hiddenFromVoiceOver }
}

extension View {
    /// Draws this real layout as a placeholder while `isLoading` is true (`.redacted(reason: .placeholder)`), hides
    /// it from VoiceOver and ignores taps. When loading ends the same layout shows its content.
    public func skeleton(_ isLoading: Bool) -> some View {
        redacted(reason: SkeletonBehaviour.redaction(isLoading: isLoading))
            .accessibilityHidden(SkeletonBehaviour.isHidden(isLoading: isLoading))
            .allowsHitTesting(isLoading ? SkeletonBehaviour.allowsHitTesting : true)
    }
}

enum SkeletonMetrics {
    /// Stands in for text that is drawn as a grey block and never read. Not copy.
    static let filler = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
    /// The last line of a card is shorter, as a paragraph's last line is.
    static var shortLineInset: CGFloat { UsoolSpace.scale[15] }
}

/// A placeholder for content that has not arrived: one line of text, or a card with a title and two lines. Both
/// are real `UsoolText` and `Card` layouts drawn with `.redacted(reason: .placeholder)`, so they scale with
/// Dynamic Type like the content they stand in for. For a layout the screen already has, use `.skeleton(_:)`.
public struct Skeleton: View {
    public enum Variant: CaseIterable, Sendable {
        case line, card
    }

    private let variant: Variant

    public init(_ variant: Variant) {
        self.variant = variant
    }

    private func line(_ style: UsoolFont.Style = .bodyS, weight: UsoolFonts.SansWeight? = nil) -> some View {
        UsoolText(verbatim: SkeletonMetrics.filler, style: style, weight: weight)
    }

    public var body: some View {
        Group {
            switch variant {
            case .line:
                line()
            case .card:
                Card {
                    line(.bodyS, weight: .bold)
                    line(.captionS)
                    line(.captionS).padding(.trailing, SkeletonMetrics.shortLineInset)
                }
            }
        }
        .skeleton(true)
    }
}

#if DEBUG
#Preview("Line") {
    Skeleton(.line).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Card") {
    Skeleton(.card).padding(20).background(UsoolColor.Surface.canvas)
}

#Preview("Real layout, loading") {
    Card {
        UsoolText(verbatim: PreviewSamples.circleNearYouJumuah, style: .bodyS, weight: .bold)
        UsoolText(
            verbatim: NearYouList.detailText(
                name: PreviewSamples.syntheticPartnerName, time: PreviewSamples.syntheticJumuahTime()
            ),
            style: .captionS, color: UsoolColor.Text.muted
        )
    }
    .skeleton(true)
    .padding(20)
    .background(UsoolColor.Surface.canvas)
}

#Preview("Line and card, AX3") {
    ScrollView {
        VStack(spacing: 16) {
            Skeleton(.line)
            Skeleton(.card)
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Line and card, AX5") {
    ScrollView {
        VStack(spacing: 16) {
            Skeleton(.line)
            Skeleton(.card)
        }
        .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
