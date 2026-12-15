import SwiftUI
import UsoolDesign

/// A button on the Opening: a finished title and what to do. The title is the approved copy (Content Spec 7.1) and
/// is never localised again.
public struct SplashAction {
    public let title: String
    let perform: () -> Void

    public init(title: String, perform: @escaping () -> Void) {
        self.title = title
        self.perform = perform
    }
}

/// Sizes from the frame (`prototype/Splash.dc.html`) that no token names, kept in one place so the live view and the
/// snapshot layout cannot drift apart. Colours and type are tokens.
enum SplashMetrics {
    static var topPadding: CGFloat { UsoolSpace.scale[16] }
    static var horizontalPadding: CGFloat { UsoolSpace.scale[13] }
    static var bottomPadding: CGFloat { UsoolSpace.scale[12] }
    /// The gap between the logo group, the rule, the dedication and the Arabic phrase.
    static var columnSpacing: CGFloat { UsoolSpace.scale[12] }
    static var logoSpacing: CGFloat { UsoolSpace.scale[6] }
    static var bottomSpacing: CGFloat { UsoolSpace.scale[9] }
    static var linkLift: CGFloat { UsoolSpace.scale[4] }
    static var logoSize: CGFloat { 64 }
    static var ruleWidth: CGFloat { 48 }
    static var ruleHeight: CGFloat { 2 }
    static var dedicationWidth: CGFloat { 310 }
    static var barWidth: CGFloat { 120 }
    static var barHeight: CGFloat { 3 }
    static var patternSize: CGFloat { 420 }
    static var patternTop: CGFloat { 150 }
    static var patternLeading: CGFloat { -15 }
    static var patternOpacity: Double { 0.14 }
    /// The frame's bar track is `#1F1F1F`, which is white at 12% on black. No token holds that grey.
    static var trackOpacity: Double { 0.12 }
    /// With Reduce Motion the frame's bar stops where its animation starts: a fill of 40% at the left.
    static var stillFill: Double { 0.4 }
    static let gold = UsoolColor.Brand.gold
    static let green = UsoolColor.Brand.green
    static let onBlack = UsoolColor.Text.onDark
    static let mutedOnBlack = UsoolColor.Text.onDarkMuted
    static let black = UsoolColor.Brand.black
}

/// The two squares of the Opening mark and pattern (the frame's SVG, a 24 unit box): a square and the same square
/// turned 45 degrees about the centre.
struct OpeningSquares: Shape {
    func path(in rect: CGRect) -> Path {
        let unit = rect.width / 24
        let square = CGRect(x: rect.minX + 5 * unit, y: rect.minY + 5 * unit, width: 14 * unit, height: 14 * unit)
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let turn = CGAffineTransform(translationX: centre.x, y: centre.y)
            .rotated(by: .pi / 4)
            .translatedBy(x: -centre.x, y: -centre.y)
        var path = Path(square)
        path.addPath(Path(square).applying(turn))
        return path
    }
}

/// A circle of `radius` units (of 24) at the centre of the box.
struct OpeningCircle: Shape {
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let unit = rect.width / 24
        let size = radius * 2 * unit
        return Path(ellipseIn: CGRect(x: rect.midX - size / 2, y: rect.midY - size / 2, width: size, height: size))
    }
}

/// The logo: gold outline squares around a brand-green dot.
struct OpeningMark: View {
    var body: some View {
        ZStack {
            OpeningSquares().stroke(SplashMetrics.gold, lineWidth: 1.2 * SplashMetrics.logoSize / 24)
            OpeningCircle(radius: 2.4).fill(SplashMetrics.green)
        }
        .frame(width: SplashMetrics.logoSize, height: SplashMetrics.logoSize)
    }
}

/// The faint pattern behind the content (03 section 5: eight-point pattern at 14% on black).
struct OpeningPattern: View {
    var body: some View {
        ZStack {
            OpeningSquares().stroke(SplashMetrics.gold, lineWidth: 0.12 * SplashMetrics.patternSize / 24)
            OpeningCircle(radius: 4.2).stroke(SplashMetrics.gold, lineWidth: 0.12 * SplashMetrics.patternSize / 24)
        }
        .frame(width: SplashMetrics.patternSize, height: SplashMetrics.patternSize)
        .opacity(SplashMetrics.patternOpacity)
        .accessibilityHidden(true)
    }
}

/// The loading bar: a track and a fill that is a share of it. It has a label and no value, because it measures
/// nothing a person needs to hear.
struct OpeningLoadingBar: View {
    let label: String
    let fraction: Double

    var body: some View {
        Capsule()
            .fill(SplashMetrics.onBlack.opacity(SplashMetrics.trackOpacity))
            .frame(width: SplashMetrics.barWidth, height: SplashMetrics.barHeight)
            .overlay(alignment: .leading) {
                Capsule().fill(SplashMetrics.green).frame(width: SplashMetrics.barWidth * fraction)
            }
            .clipShape(Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
    }
}

/// A sentence that carries one `**bold**` phrase, drawn in gold. `base` is the weight of the plain words, `accent` the
/// weight of the gold ones. VoiceOver reads the sentence without the markers.
struct OpeningMarkedText: View {
    let source: String
    let style: UsoolFont.Style
    let base: UsoolFonts.SansWeight
    let accent: UsoolFonts.SansWeight
    let color: Color
    let alignment: TextAlignment
    @ScaledMetric private var lineSpacing: CGFloat
    @ScaledMetric private var tracking: CGFloat

    init(
        _ source: String, style: UsoolFont.Style, base: UsoolFonts.SansWeight, accent: UsoolFonts.SansWeight,
        color: Color, alignment: TextAlignment
    ) {
        self.source = source
        self.style = style
        self.base = base
        self.accent = accent
        self.color = color
        self.alignment = alignment
        _lineSpacing = ScaledMetric(wrappedValue: UsoolFont.lineSpacing(style), relativeTo: style.relativeTo)
        _tracking = ScaledMetric(wrappedValue: UsoolFont.tracking(style), relativeTo: style.relativeTo)
    }

    private var attributed: AttributedString {
        var result = AttributedString()
        for run in InlineMarkup.runs(source) {
            var part = AttributedString(run.text)
            part.font = UsoolFont.font(style, weight: run.isBold ? accent : base)
            part.foregroundColor = run.isBold ? SplashMetrics.gold : color
            result += part
        }
        return result
    }

    var body: some View {
        Text(attributed)
            .tracking(max(tracking, UsoolFont.ligatureFreeTracking))
            .lineSpacing(lineSpacing)
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text(verbatim: InlineMarkup.plain(source)))
    }
}

/// The one layout. The live view puts it in a scroll view; the snapshots draw it at a fixed minimum height.
struct SplashDedicationLayout: View {
    let bismillah: String
    let wordmark: String
    let dedication: String
    let sadaqahJariyah: String
    let loadingLabel: String
    let begin: SplashAction
    let firstTime: SplashAction?
    let barFraction: Double
    var minHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            ArabicText(bismillah, style: .l, color: SplashMetrics.gold, isCentered: true)
            middle
                .padding(.vertical, SplashMetrics.columnSpacing)
                .frame(maxHeight: .infinity)
            bottom
        }
        .padding(.top, SplashMetrics.topPadding)
        .padding(.horizontal, SplashMetrics.horizontalPadding)
        .padding(.bottom, SplashMetrics.bottomPadding)
        .frame(maxWidth: .infinity, minHeight: minHeight)
        .background(alignment: .topLeading) {
            OpeningPattern().offset(x: SplashMetrics.patternLeading, y: SplashMetrics.patternTop)
        }
        .background(SplashMetrics.black)
        .clipped()
    }

    private var middle: some View {
        VStack(spacing: SplashMetrics.columnSpacing) {
            VStack(spacing: SplashMetrics.logoSpacing) {
                OpeningMark()
                UsoolText(verbatim: wordmark, style: .display, color: SplashMetrics.onBlack, alignment: .center)
            }
            // The logo and the wordmark repeat the name the loading bar already speaks, so VoiceOver skips them.
            .accessibilityHidden(true)
            Capsule()
                .fill(SplashMetrics.gold)
                .frame(width: SplashMetrics.ruleWidth, height: SplashMetrics.ruleHeight)
                .accessibilityHidden(true)
            OpeningMarkedText(
                dedication, style: .titleM, base: .semibold, accent: .extrabold, color: SplashMetrics.onBlack,
                alignment: .center
            )
            .frame(maxWidth: SplashMetrics.dedicationWidth)
            ArabicText(sadaqahJariyah, style: .m, color: SplashMetrics.mutedOnBlack, isCentered: true)
        }
    }

    private var bottom: some View {
        VStack(spacing: SplashMetrics.bottomSpacing) {
            OpeningLoadingBar(label: loadingLabel, fraction: barFraction)
            VerbatimPillButton(title: begin.title, variant: .primary, action: begin.perform)
            if let firstTime {
                Button(action: firstTime.perform) {
                    OpeningMarkedText(
                        firstTime.title, style: .bodyS, base: .semibold, accent: .extrabold,
                        color: SplashMetrics.mutedOnBlack, alignment: .center
                    )
                    .padding(.horizontal, UsoolSpace.scale[6])
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressOpacityButtonStyle())
                .padding(.top, -SplashMetrics.linkLift)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// The Opening: the Bismillah, the logo, the dedication, "sadaqah jariyah" in Arabic, a loading bar and the way in.
/// It is shown on every launch and nothing in it may be shortened (CLAUDE.md, Content Spec 7.1).
///
/// Every string is an input and comes from the approved copy (the app catalog's `opening.*` keys); the view types
/// and edits none of it. The Arabic goes through `ArabicText`, so it is set right to left on its own view, tagged
/// for the Arabic voice, and given room for its marks. VoiceOver reads, in order: the Bismillah, the dedication, the
/// Arabic phrase, the loading bar's label, "Bismillah, let's begin", and (first launch only) the Welcome link; the
/// logo, wordmark and rule are decoration.
///
/// There is no timer. The screen decides when the Opening advances (PRD 6.0: at least 2.0 s and the first load done,
/// capped at 3.0 s, 0.5 s before a tap counts) and passes the bar's `progress`; the two buttons go out through
/// closures. With Reduce Motion the bar stops at a fixed fill and `progress` is ignored (03 section 6).
public struct SplashDedication: View {
    static let stillFill = SplashMetrics.stillFill

    /// How much of the bar is filled: the given progress (0...1), or with Reduce Motion a fixed, still fill.
    static func barFraction(progress: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return stillFill }
        guard !progress.isNaN else { return 0 }
        return min(max(progress, 0), 1)
    }

    /// The bar's animation as progress changes, or nil with Reduce Motion.
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: UsoolMotion.base)
    }

    private let bismillah: String
    private let wordmark: String
    private let dedication: String
    private let sadaqahJariyah: String
    private let loadingLabel: String
    private let begin: SplashAction
    private let firstTime: SplashAction?
    private let progress: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        bismillah: String,
        wordmark: String,
        dedication: String,
        sadaqahJariyah: String,
        loadingLabel: String,
        progress: Double,
        begin: SplashAction,
        firstTime: SplashAction? = nil
    ) {
        self.bismillah = bismillah
        self.wordmark = wordmark
        self.dedication = dedication
        self.sadaqahJariyah = sadaqahJariyah
        self.loadingLabel = loadingLabel
        self.progress = progress
        self.begin = begin
        self.firstTime = firstTime
    }

    public var body: some View {
        ScrollView {
            // The clear view makes the content at least as tall as the screen, so the bar and buttons sit at the
            // bottom; at accessibility sizes the content is taller and scrolls.
            ZStack {
                Color.clear.containerRelativeFrame(.vertical).accessibilityHidden(true)
                SplashDedicationLayout(
                    bismillah: bismillah, wordmark: wordmark, dedication: dedication, sadaqahJariyah: sadaqahJariyah,
                    loadingLabel: loadingLabel, begin: begin, firstTime: firstTime,
                    barFraction: Self.barFraction(progress: progress, reduceMotion: reduceMotion)
                )
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(SplashMetrics.black)
        .ignoresSafeArea(.container, edges: .top)
        .animation(Self.animation(reduceMotion: reduceMotion), value: progress)
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleSplash(progress: Double = 0.4, firstTime: Bool = true) -> SplashDedication {
    SplashDedication(
        bismillah: Samples.openingBismillah, wordmark: Samples.openingWordmark,
        dedication: Samples.openingDedication, sadaqahJariyah: Samples.openingSadaqahJariyah,
        loadingLabel: Samples.openingLoadingLabel, progress: progress,
        begin: SplashAction(title: Samples.openingBegin, perform: {}),
        firstTime: firstTime ? SplashAction(title: Samples.openingFirstTime, perform: {}) : nil
    )
}

#Preview("First launch") {
    sampleSplash()
}

#Preview("Returning launch, no Welcome link") {
    sampleSplash(progress: 0.7, firstTime: false)
}

#Preview("AX3") {
    sampleSplash().dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    sampleSplash().dynamicTypeSize(.accessibility5)
}
#endif
