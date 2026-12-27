import SwiftUI
import UsoolDesign

enum OfflineBannerMetrics {
    static var padding: CGFloat { UsoolSpace.scale[8] }
    static var spacing: CGFloat { UsoolSpace.scale[6] }
    /// The glyph is 20 pt at the default size and grows with text, up to 32 pt.
    static var glyphSize: CGFloat { 20 }
    static var glyphLimit: CGFloat { 32 }
    static let fill = UsoolColor.Surface.blueTint
    static let textColor = UsoolColor.Text.primary
    static let iconColor = UsoolColor.Brand.blue
}

/// A calm line that says the phone is offline and that lessons and guides still work (Content Spec 7.7,
/// `banner.offline`). It knows nothing about the network: the screen shows it when its own monitor (in
/// `UsoolPlatform`) says so, and passes the copy in. It is not a button and is not announced; it is one
/// static-text element in the reading order of the screen.
public struct OfflineBanner: View {
    static let iconIsDecorative = true
    static let traits: AccessibilityTraits = []

    private let message: LocalizedStringResource
    @ScaledMetric(relativeTo: .body) private var scaledGlyph = OfflineBannerMetrics.glyphSize

    public init(message: LocalizedStringResource) {
        self.message = message
    }

    public var body: some View {
        let glyph = min(scaledGlyph, OfflineBannerMetrics.glyphLimit)
        HStack(alignment: .top, spacing: OfflineBannerMetrics.spacing) {
            Image(systemName: "wifi.slash")
                .resizable()
                .scaledToFit()
                .frame(width: glyph, height: glyph)
                .foregroundStyle(OfflineBannerMetrics.iconColor)
                .accessibilityHidden(Self.iconIsDecorative)
            UsoolText(
                verbatim: String(localized: message), style: .bodyS, color: OfflineBannerMetrics.textColor,
                lineHeight: .declared
            )
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(OfflineBannerMetrics.padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(OfflineBannerMetrics.fill))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(Self.traits)
    }
}

#if DEBUG
#Preview("Offline") {
    OfflineBanner(message: PreviewSamples.resource(PreviewSamples.bannerOffline))
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Offline, AX3") {
    ScrollView {
        OfflineBanner(message: PreviewSamples.resource(PreviewSamples.bannerOffline)).padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Offline, AX5") {
    ScrollView {
        OfflineBanner(message: PreviewSamples.resource(PreviewSamples.bannerOffline)).padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
