import SwiftUI
import UsoolDesign

/// The logo and the app's name in a row, as the tour header and Welcome draw them (`TourBody.dc.html` lines 20 to
/// 22, `Main.dc.html` lines 22 to 24). Decoration: VoiceOver skips it, the screen's own title says where you are.
public struct UsoolWordmark: View {
    public enum Size: Sendable {
        /// Welcome: a 28 pt logo and a small title.
        case regular
        /// The tour header: a 24 pt logo and a headline.
        case compact

        var logo: CGFloat { self == .regular ? 28 : 24 }
        var style: UsoolFont.Style { self == .regular ? .titleS : .headline }
    }

    private let name: String
    private let size: Size

    public init(_ name: String, size: Size = .regular) {
        self.name = name
        self.size = size
    }

    public var body: some View {
        HStack(spacing: UsoolSpace.scale[5]) {
            LightMark(size: size.logo)
            UsoolText(verbatim: name, style: size.style, color: UsoolColor.Green.s700)
        }
        .accessibilityHidden(true)
    }
}

/// The logo on a light screen: green outline squares around a gold dot.
struct LightMark: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            OpeningSquares().stroke(UsoolColor.Brand.green, lineWidth: 1.6 * size / 24)
            OpeningCircle(radius: 2.4).fill(UsoolColor.Brand.gold)
        }
        .frame(width: size, height: size)
        .accessibilityIgnoresInvertColors()
    }
}

/// The tour's first preview (`TourBody.dc.html` lines 37 to 44): the Opening's gold mark and the name on black,
/// with the profile's tagline. Decoration, hidden from VoiceOver; the stop's text says the same.
public struct TourIntroPreview: View {
    static var logoSize: CGFloat { 52 }

    private let name: String
    private let tagline: String

    public init(name: String, tagline: String) {
        self.name = name
        self.tagline = tagline
    }

    public var body: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            ZStack {
                OpeningSquares().stroke(UsoolColor.Brand.gold, lineWidth: 1.2 * Self.logoSize / 24)
                OpeningCircle(radius: 2.4).fill(UsoolColor.Brand.green)
            }
            .frame(width: Self.logoSize, height: Self.logoSize)
            UsoolText(verbatim: name, style: .titleM, color: UsoolColor.Text.onDark, alignment: .center)
            // The frame's rule between the name and the tagline (line 41): 40 by 2, radius 1.
            RoundedRectangle(cornerRadius: 1, style: .continuous).fill(UsoolColor.Brand.gold)
                .frame(width: 40, height: 2)
            UsoolText(verbatim: tagline, style: .caption, color: UsoolColor.Text.onDarkMuted, alignment: .center)
        }
        .padding(UsoolSpace.scale[8])
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Brand.black))
        .accessibilityIgnoresInvertColors()
        .accessibilityHidden(true)
    }
}

/// The Today stop's preview (`TourBody.dc.html` lines 63 to 67): the Continue card in miniature, with the
/// profile's lesson and how far along it is. Decoration, hidden from VoiceOver.
public struct TourContinuePreview: View {
    private let kicker: String
    private let title: String
    private let progress: Double

    /// - Parameter progress: 0 to 1.
    public init(kicker: String, title: String, progress: Double) {
        self.kicker = kicker
        self.title = title
        self.progress = progress
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
            UsoolText(verbatim: kicker, style: .kicker, color: UsoolColor.Gold.s700)
            UsoolText(verbatim: title, style: .bodyS, weight: .bold)
            ProgressBar(value: progress)
        }
        .padding(UsoolSpace.scale[7])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.goldTint))
        .accessibilityHidden(true)
    }
}

/// The Path stop's preview (`TourBody.dc.html` lines 73 to 103): the two filters, one stage with its bar, and two
/// lesson rows, the first ticked when the profile has done it. Decoration, hidden from VoiceOver.
public struct TourPathPreview: View {
    private let filters: [String]
    private let selectedFilter: Int
    private let stageNumber: String
    private let stageTitle: String
    private let stageProgress: Double
    private let firstRow: String
    private let firstDone: Bool
    private let secondRow: String
    private let essentialLabel: String?

    public init(
        filters: [String], selectedFilter: Int, stageNumber: String, stageTitle: String, stageProgress: Double,
        firstRow: String, firstDone: Bool, secondRow: String, essentialLabel: String?
    ) {
        self.filters = filters
        self.selectedFilter = selectedFilter
        self.stageNumber = stageNumber
        self.stageTitle = stageTitle
        self.stageProgress = stageProgress
        self.firstRow = firstRow
        self.firstDone = firstDone
        self.secondRow = secondRow
        self.essentialLabel = essentialLabel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
            HStack(spacing: UsoolSpace.scale[2]) {
                ForEach(Array(filters.enumerated()), id: \.offset) { index, label in
                    UsoolText(
                        verbatim: label, style: .captionS, weight: index == selectedFilter ? .bold : .semibold,
                        color: index == selectedFilter ? UsoolColor.Green.s700 : UsoolColor.Text.secondary,
                        alignment: .center
                    )
                    .padding(.vertical, UsoolSpace.scale[3])
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: UsoolRadius.s, style: .continuous)
                            .fill(index == selectedFilter ? UsoolColor.Surface.card : .clear)
                    )
                }
            }
            .padding(UsoolSpace.scale[1])
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.s, style: .continuous).fill(UsoolColor.Surface.muted)
            )
            HStack(spacing: UsoolSpace.scale[5]) {
                UsoolText(verbatim: stageNumber, style: .caption, weight: .bold, color: UsoolColor.Gold.s900)
                    .frame(width: UsoolSpace.scale[12], height: UsoolSpace.scale[12])
                    .background(Circle().fill(UsoolColor.Surface.goldTint))
                VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                    UsoolText(verbatim: stageTitle, style: .caption, weight: .bold)
                    ProgressBar(value: stageProgress)
                }
            }
            row(firstRow, done: firstDone, tag: nil)
            row(secondRow, done: false, tag: essentialLabel)
        }
        .accessibilityHidden(true)
    }

    private func row(_ title: String, done: Bool, tag: String?) -> some View {
        HStack(spacing: UsoolSpace.scale[4]) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(done ? UsoolColor.Green.s700 : UsoolColor.Border.radioOff)
            UsoolText(verbatim: title, style: .captionS)
            if let tag {
                Tag(verbatim: tag, variant: .essential)
            }
        }
    }
}

#if DEBUG
#Preview("Tour previews") {
    VStack(spacing: UsoolSpace.scale[8]) {
        UsoolWordmark(PreviewSamples.openingWordmark, size: .compact)
        TourIntroPreview(name: PreviewSamples.openingWordmark, tagline: PreviewSamples.openingLoadingLabel)
        TourContinuePreview(
            kicker: OnboardingSamples.welcomeStartQuestion, title: OnboardingSamples.welcomeTitle, progress: 0.27
        )
    }
    .padding()
    .background(UsoolColor.Surface.canvas)
}
#endif
