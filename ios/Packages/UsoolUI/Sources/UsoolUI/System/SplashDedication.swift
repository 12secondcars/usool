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
    static var patternOpacity: Double { 0.14 }
    /// The frame's bar track is `#1F1F1F`, which is white at 12% on black. No token holds that grey.
    static var trackOpacity: Double { 0.12 }
    /// The frame's bar segment is 40% of the track; with Reduce Motion it stops as a still fill of 40% at the left.
    static var stillFill: Double { 0.4 }
    /// The frame's `usool-load` animation: 1.4 s, ease in and out, repeating.
    static var loadDuration: Double { 1.4 }
    /// The frame's keyframes move the segment from -100% to 250% of its own width.
    static var loadStart: CGFloat { -1 }
    static var loadEnd: CGFloat { 2.5 }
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
        // The gold and green mark keeps its colours under Smart Invert (03 section 8).
        .accessibilityIgnoresInvertColors()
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

/// The pattern layer behind the content, centred across the screen at every width (so on the logo, which is centred),
/// and at the frame's distance from the top.
struct OpeningPatternLayer: View {
    var body: some View {
        // The layer is exactly as wide as the screen, so a pattern wider than the screen overflows both sides equally.
        Color.clear.overlay(alignment: .top) {
            OpeningPattern().offset(y: SplashMetrics.patternTop)
        }
    }
}

/// The loading bar, as in the frame: a track with a segment 40% of its width that slides across, over and over. It
/// has a label and no value, because the frame's bar measures nothing a person needs to hear. With Reduce Motion the
/// segment stays still at the left.
struct OpeningLoadingBar: View {
    let label: String
    let reduceMotion: Bool
    /// Set by a test to hold the segment at one point of the slide; the app leaves it nil and the bar slides.
    private let fixedPhase: Double?
    @State private var phase: Double

    init(label: String, reduceMotion: Bool, phase: Double? = nil) {
        self.label = label
        self.reduceMotion = reduceMotion
        fixedPhase = phase
        _phase = State(initialValue: phase ?? 0)
    }

    static var segmentWidth: CGFloat { SplashMetrics.barWidth * SplashMetrics.stillFill }

    /// Where the segment's left edge sits, from the track's left edge, for a phase from 0 to 1 of the slide.
    static func segmentOffset(phase: Double, reduceMotion: Bool) -> CGFloat {
        guard !reduceMotion else { return 0 }
        let clamped = CGFloat(min(max(phase.isNaN ? 0 : phase, 0), 1))
        return segmentWidth * (SplashMetrics.loadStart + (SplashMetrics.loadEnd - SplashMetrics.loadStart) * clamped)
    }

    /// The repeating slide, or nil with Reduce Motion.
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: SplashMetrics.loadDuration).repeatForever(autoreverses: false)
    }

    var body: some View {
        Capsule()
            .fill(SplashMetrics.onBlack.opacity(SplashMetrics.trackOpacity))
            .frame(width: SplashMetrics.barWidth, height: SplashMetrics.barHeight)
            .overlay(alignment: .leading) {
                Capsule().fill(SplashMetrics.green)
                    .frame(width: Self.segmentWidth)
                    .offset(x: Self.segmentOffset(phase: phase, reduceMotion: reduceMotion))
            }
            .clipShape(Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
            .onAppear {
                guard fixedPhase == nil, let animation = Self.animation(reduceMotion: reduceMotion) else { return }
                withAnimation(animation) { phase = 1 }
            }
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
    /// The frame declares a line height on the dedication (`line-height: 1.5`, `Splash.dc.html:36`), so it takes the
    /// table's (rule B, ADR 025). The "new here" link declares none and keeps the font's own line.
    let declaresLineHeight: Bool
    @ScaledMetric private var tracking: CGFloat

    init(
        _ source: String, style: UsoolFont.Style, base: UsoolFonts.SansWeight, accent: UsoolFonts.SansWeight,
        color: Color, alignment: TextAlignment, declaresLineHeight: Bool = false
    ) {
        self.source = source
        self.style = style
        self.base = base
        self.accent = accent
        self.color = color
        self.alignment = alignment
        self.declaresLineHeight = declaresLineHeight
        _tracking = ScaledMetric(wrappedValue: UsoolFont.tracking(style), relativeTo: style.relativeTo)
    }

    var attributed: AttributedString {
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
            .usoolLineHeight(style, ifDeclared: declaresLineHeight)
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text(verbatim: InlineMarkup.plain(source)))
    }
}

/// Moves VoiceOver's focus to a view when the caller gave a binding (PRD 6.0: focus moves to the begin button when
/// the Opening appears). With no binding it adds nothing.
struct OpeningFocus: ViewModifier {
    let binding: AccessibilityFocusState<Bool>.Binding?

    func body(content: Content) -> some View {
        if let binding {
            content.accessibilityFocused(binding)
        } else {
            content
        }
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
    let reduceMotion: Bool
    var minHeight: CGFloat = 0
    var beginFocus: AccessibilityFocusState<Bool>.Binding?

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
        .background(alignment: .top) { OpeningPatternLayer() }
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
                alignment: .center, declaresLineHeight: true
            )
            .frame(maxWidth: SplashMetrics.dedicationWidth)
            ArabicText(sadaqahJariyah, style: .m, color: SplashMetrics.mutedOnBlack, isCentered: true)
        }
    }

    private var bottom: some View {
        VStack(spacing: SplashMetrics.bottomSpacing) {
            OpeningLoadingBar(label: loadingLabel, reduceMotion: reduceMotion)
            VerbatimPillButton(title: begin.title, variant: .primary, action: begin.perform)
                .modifier(OpeningFocus(binding: beginFocus))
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
/// capped at 3.0 s, 0.5 s before a tap counts); the two buttons go out through closures. The loading bar is the
/// frame's: a segment sliding across, not a measure of progress, so there is no progress input. With Reduce Motion
/// the segment stays still (03 section 6). `beginFocus`, when given, is the accessibility focus binding of the begin
/// button, so the screen can move VoiceOver there (PRD 6.0).
public struct SplashDedication: View {
    private let bismillah: String
    private let wordmark: String
    private let dedication: String
    private let sadaqahJariyah: String
    private let loadingLabel: String
    private let begin: SplashAction
    private let firstTime: SplashAction?
    private let beginFocus: AccessibilityFocusState<Bool>.Binding?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        bismillah: String,
        wordmark: String,
        dedication: String,
        sadaqahJariyah: String,
        loadingLabel: String,
        begin: SplashAction,
        firstTime: SplashAction? = nil,
        beginFocus: AccessibilityFocusState<Bool>.Binding? = nil
    ) {
        self.bismillah = bismillah
        self.wordmark = wordmark
        self.dedication = dedication
        self.sadaqahJariyah = sadaqahJariyah
        self.loadingLabel = loadingLabel
        self.begin = begin
        self.firstTime = firstTime
        self.beginFocus = beginFocus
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
                    reduceMotion: reduceMotion, beginFocus: beginFocus
                )
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(SplashMetrics.black)
        .ignoresSafeArea(.container, edges: .top)
    }
}

#if DEBUG
private typealias Samples = PreviewSamples

private func sampleSplash(firstTime: Bool = true) -> SplashDedication {
    SplashDedication(
        bismillah: Samples.openingBismillah, wordmark: Samples.openingWordmark,
        dedication: Samples.openingDedication, sadaqahJariyah: Samples.openingSadaqahJariyah,
        loadingLabel: Samples.openingLoadingLabel,
        begin: SplashAction(title: Samples.openingBegin, perform: {}),
        firstTime: firstTime ? SplashAction(title: Samples.openingFirstTime, perform: {}) : nil
    )
}

#Preview("First launch") {
    sampleSplash()
}

#Preview("Returning launch, no Welcome link") {
    sampleSplash(firstTime: false)
}

#Preview("AX3") {
    sampleSplash().dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    sampleSplash().dynamicTypeSize(.accessibility5)
}
#endif
