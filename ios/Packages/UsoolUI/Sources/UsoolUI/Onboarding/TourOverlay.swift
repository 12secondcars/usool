import Accessibility
import SwiftUI
import UsoolDesign

/// One stop of the quick tour as the overlay draws it: a kicker, a title, a paragraph, a few tips and the tab to
/// highlight (`nil` for the stops that point at no tab). All text comes from the caller (the content pack). The
/// paragraph and the tips may hold the placeholder `{lessonCount}`; the overlay fills it from the count it is given.
public struct TourStop: Equatable, Sendable {
    public let kicker: String
    public let title: String
    public let body: String
    public let tips: [String]
    public let highlightedTab: UsoolTab?

    public init(kicker: String, title: String, body: String, tips: [String], highlightedTab: UsoolTab?) {
        self.kicker = kicker
        self.title = title
        self.body = body
        self.tips = tips
        self.highlightedTab = highlightedTab
    }
}

/// The quick tour's chrome for one stop (PRD §6.2, prototype `TourBody`): a header with the position and Skip, a row
/// of segments, an optional preview slot, the stop's kicker, title, paragraph and tips, Back and Next, and the tab
/// strip with the current stop's tab highlighted. One component for all three profiles: the profile only changes the
/// stops the caller passes in. It holds no copy of its own; the words, the lesson count and the number of stops are
/// inputs, so "52" cannot appear here and "49" is only ever the count it is handed.
///
/// The tab strip is drawn beside the content, below the buttons, edge to edge, as the frame's own bottom bar is (the
/// frame does not draw over the app's tab bar). Because the strip is full width the overlay pads its own content by
/// 20 pt. It grows downward at every size; a screen wraps it in a scroll view at accessibility sizes.
///
/// One layout decision: at accessibility sizes the header and the two buttons stack instead of sitting side by side.
///
/// Moving between stops: the stop's text and the tab highlight fade in, with a small slide, unless Reduce Motion is
/// on, when nothing moves. VoiceOver is told the new stop's title and paragraph (an announcement at default
/// priority) rather than having its focus moved: the person is usually pressing Next again and again, and moving
/// focus off Next at every stop would make them swipe back to it each time. The frame's own text region is
/// `aria-live="polite"`, which an announcement matches.
public struct TourOverlay<Preview: View>: View {
    /// How a stop arrives. A pure choice, so a test can prove it for each Reduce Motion setting.
    enum Appearance: Equatable {
        case slideAndFade, instant
    }

    static var headerStyle: UsoolFont.Style { .micro }
    static var kickerStyle: UsoolFont.Style { .kicker }
    static var titleStyle: UsoolFont.Style { .titleL }
    static var bodyStyle: UsoolFont.Style { .bodyS }
    static var tipStyle: UsoolFont.Style { .bodyXS }
    static var horizontalPadding: CGFloat { UsoolSpace.scale[10] }
    static var minimumTargetHeight: CGFloat { 44 }
    static var titleTraits: AccessibilityTraits { .isHeader }

    static func appearance(reduceMotion: Bool) -> Appearance {
        reduceMotion ? .instant : .slideAndFade
    }

    /// A short slide up with a fade; nothing at all when Reduce Motion is on.
    static func transition(reduceMotion: Bool) -> AnyTransition {
        switch appearance(reduceMotion: reduceMotion) {
        case .slideAndFade:
            .opacity.combined(
                with: .modifier(active: TourSlide(offset: UsoolSpace.scale[6]), identity: TourSlide(offset: 0))
            )
        case .instant:
            .identity
        }
    }

    /// The animation wrapped around a change of stop; none when Reduce Motion is on.
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: UsoolMotion.base)
    }

    /// Skip is offered until the last stop, where Next is the way out.
    static func showsSkip(position: Int, count: Int) -> Bool { position < count }

    static func showsBack(position: Int) -> Bool { position > 1 }

    /// How many of the `count` segments are filled at a 1-based position (the current stop counts), clamped.
    static func filledSegments(position: Int, count: Int) -> Int { min(max(position, 0), max(count, 0)) }

    /// The text with `{lessonCount}` replaced by the count. Anything else, including other digits, is left alone.
    static func resolve(_ text: String, lessonCount: Int) -> String {
        text.replacingOccurrences(of: "{lessonCount}", with: String(lessonCount))
    }

    /// What VoiceOver is told when the stop changes: its title, then its paragraph, at default priority.
    static func announcement(for stop: TourStop, lessonCount: Int) -> AttributedString {
        var text = AttributedString("\(stop.title). \(resolve(stop.body, lessonCount: lessonCount))")
        text.accessibilitySpeechAnnouncementPriority = .default
        return text
    }

    private let stop: TourStop
    private let position: Int
    private let count: Int
    private let lessonCount: Int
    private let header: String
    private let skipTitle: String
    private let onSkip: () -> Void
    private let backTitle: String
    private let onBack: () -> Void
    private let nextTitle: String
    private let onNext: () -> Void
    private let onSelectTab: ((UsoolTab) -> Void)?
    private let preview: Preview?
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.tourReduceMotion) private var reduceMotionOverride
    @Environment(\.tourAnnouncer) private var announcer
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    /// Reduce Motion as this overlay treats it: the system setting unless a preview or a test overrides it.
    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }

    /// - Parameters:
    ///   - position: the 1-based number of this stop; `count` is how many there are (8).
    ///   - lessonCount: the number of lessons, from the content pack, for `{lessonCount}` in the stop's text.
    ///   - header: the visible words for the position, finished ("Quick tour · 3 of 8").
    ///   - nextTitle: Next's words; on the last stop the caller passes the words for leaving the tour.
    ///   - onSelectTab: runs when a tab in the strip is tapped; `nil` leaves the strip as a picture.
    ///   - preview: what to show above the text (the tab as it looks); the caller hides decoration from VoiceOver.
    public init(
        stop: TourStop,
        position: Int,
        count: Int,
        lessonCount: Int,
        header: String,
        skipTitle: String,
        onSkip: @escaping () -> Void,
        backTitle: String,
        onBack: @escaping () -> Void,
        nextTitle: String,
        onNext: @escaping () -> Void,
        onSelectTab: ((UsoolTab) -> Void)? = nil,
        @ViewBuilder preview: () -> Preview
    ) {
        self.stop = stop
        self.position = position
        self.count = count
        self.lessonCount = lessonCount
        self.header = header
        self.skipTitle = skipTitle
        self.onSkip = onSkip
        self.backTitle = backTitle
        self.onBack = onBack
        self.nextTitle = nextTitle
        self.onNext = onNext
        self.onSelectTab = onSelectTab
        self.preview = preview()
    }

    func skipTapped() { onSkip() }
    func backTapped() { onBack() }
    func nextTapped() { onNext() }

    func tabTapped(_ tab: UsoolTab) { onSelectTab?(tab) }

    /// The text the overlay draws for the stop, with the lesson count filled in.
    var drawnBody: String { Self.resolve(stop.body, lessonCount: lessonCount) }
    var drawnTips: [String] { stop.tips.map { Self.resolve($0, lessonCount: lessonCount) } }

    /// What VoiceOver says for the header: "Step 3 of 8", from the generic key.
    static func spokenPosition(_ position: Int, count: Int, locale: Locale) -> String {
        OnboardingStepPosition.spoken(step: position, count: count, locale: locale)
    }

    var spokenPosition: String { Self.spokenPosition(position, count: count, locale: locale) }

    private var tabSelection: ((UsoolTab) -> Void)? {
        guard onSelectTab != nil else { return nil }
        return { tab in tabTapped(tab) }
    }

    private var upperContent: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            headerRow
            TourSegments(filled: Self.filledSegments(position: position, count: count), count: count)
            if let preview { previewCard(preview) }
            stopText.frame(maxHeight: fillsHeight ? .infinity : nil, alignment: .top)
            actions
        }
        .padding(.horizontal, Self.horizontalPadding)
        .padding(.bottom, UsoolSpace.scale[7])
    }

    /// Set by `fillingHeight(_:)` (TourOverlay+Filling.swift).
    var fillsHeight = false

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            upperContent
            TourTabStrip(highlighted: stop.highlightedTab, onSelect: tabSelection)
                .animation(Self.animation(reduceMotion: reduceMotion), value: stop.highlightedTab)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: position) {
            announcer.announce(Self.announcement(for: stop, lessonCount: lessonCount))
        }
    }

    @ViewBuilder private var headerRow: some View {
        let label = UsoolText(
            verbatim: header, style: Self.headerStyle, weight: .semibold, color: UsoolColor.Text.muted
        )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenPosition)
            .accessibilityAddTraits(.isStaticText)
        let skip = TourSkipButton(title: skipTitle, action: skipTapped)
        let showsSkip = Self.showsSkip(position: position, count: count)
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
                label
                if showsSkip { skip }
            }
        } else {
            HStack(spacing: UsoolSpace.scale[5]) {
                label.frame(maxWidth: .infinity, alignment: .leading)
                if showsSkip { skip }
            }
            .frame(minHeight: Self.minimumTargetHeight)
        }
    }

    private func previewCard(_ content: Preview) -> some View {
        content
            .padding(UsoolSpace.scale[7])
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: UsoolRadius.xxl, style: .continuous).fill(UsoolColor.Surface.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: UsoolRadius.xxl, style: .continuous)
                    .strokeBorder(UsoolColor.Border.default, lineWidth: 1)
            )
    }

    private var stopText: some View {
        TourStopArrival(position: position, reduceMotion: reduceMotion) {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                    UsoolText(verbatim: stop.kicker, style: Self.kickerStyle, color: UsoolColor.Gold.s700)
                    UsoolText(verbatim: stop.title, style: Self.titleStyle)
                        .accessibilityAddTraits(Self.titleTraits)
                    UsoolText(verbatim: drawnBody, style: Self.bodyStyle, color: UsoolColor.Text.secondary)
                }
                VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                    ForEach(Array(drawnTips.enumerated()), id: \.offset) { _, tip in
                        TourTipRow(text: tip)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var actions: some View {
        let back = OnboardingActionButton(title: backTitle, variant: .secondary, action: backTapped)
        let next = OnboardingActionButton(
            title: nextTitle, variant: .primary, trailingSymbol: "arrow.right", action: nextTapped
        )
        if typeSize.isAccessibilitySize {
            VStack(spacing: UsoolSpace.scale[5]) {
                next
                if Self.showsBack(position: position) { back }
            }
        } else {
            HStack(spacing: UsoolSpace.scale[5]) {
                if Self.showsBack(position: position) { back }
                next
            }
        }
    }
}

extension TourOverlay where Preview == EmptyView {
    /// An overlay with no preview above the text.
    public init(
        stop: TourStop,
        position: Int,
        count: Int,
        lessonCount: Int,
        header: String,
        skipTitle: String,
        onSkip: @escaping () -> Void,
        backTitle: String,
        onBack: @escaping () -> Void,
        nextTitle: String,
        onNext: @escaping () -> Void,
        onSelectTab: ((UsoolTab) -> Void)? = nil
    ) {
        self.stop = stop
        self.position = position
        self.count = count
        self.lessonCount = lessonCount
        self.header = header
        self.skipTitle = skipTitle
        self.onSkip = onSkip
        self.backTitle = backTitle
        self.onBack = onBack
        self.nextTitle = nextTitle
        self.onNext = onNext
        self.onSelectTab = onSelectTab
        self.preview = nil
    }
}

/// One tip: the frame's green tick and the words. The tick is decoration. The frame aligns the tick to the top of
/// the row with 2 pt above it (`TourBody.dc.html:199`), 10 pt before the words. The tick is lane A's `FrameTick` (the
/// same path on the same 24 unit grid), stroked with the tour's own width.
struct TourTipRow: View {
    let text: String
    /// The tip's `stroke-width="2.6"` on `FrameTick`'s grid (the lesson icon's tick is 3, `FrameTick.strokeUnits`).
    static var tickStrokeUnits: CGFloat { 2.6 }

    /// Round ends and joins, `tickStrokeUnits` of the grid wide at `box` points.
    static func tickStyle(box: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: box * tickStrokeUnits / FrameTick.grid, lineCap: .round, lineJoin: .round)
    }

    /// The frame's 16 pt box, which grows with the text size as the start list's chevron box does.
    @ScaledMetric(relativeTo: .body) private var tickBox = UsoolSpace.scale[8]

    var body: some View {
        HStack(alignment: .top, spacing: UsoolSpace.scale[5]) {
            FrameTick()
                .stroke(UsoolColor.Green.s700, style: Self.tickStyle(box: tickBox))
                .frame(width: tickBox, height: tickBox)
                .padding(.top, UsoolSpace.scale[1])
                .accessibilityHidden(true)
            UsoolText(verbatim: text, style: TourOverlay<EmptyView>.tipStyle, color: UsoolColor.Text.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// How a stop's text arrives when the position changes: a new identity, the transition and the animation, all from
/// the Reduce Motion rules. A `View` (not a modifier) so a test can read what it applies off-window.
struct TourStopArrival<Content: View>: View {
    let position: Int
    let reduceMotion: Bool
    let content: Content

    var body: some View {
        content
            .id(position)
            .transition(TourOverlay<EmptyView>.transition(reduceMotion: reduceMotion))
            .animation(TourOverlay<EmptyView>.animation(reduceMotion: reduceMotion), value: position)
    }
}

extension TourStopArrival {
    init(position: Int, reduceMotion: Bool, @ViewBuilder content: () -> Content) {
        self.init(position: position, reduceMotion: reduceMotion, content: content())
    }
}

/// A small upward offset that goes to zero as a stop arrives.
private struct TourSlide: ViewModifier {
    let offset: CGFloat

    func body(content: Content) -> some View { content.offset(y: offset) }
}

/// The row of segments, one per stop; filled ones are green. Decoration: the header and the spoken position carry
/// the same information in words.
private struct TourSegments: View {
    let filled: Int
    let count: Int

    var body: some View {
        HStack(spacing: UsoolSpace.scale[2]) {
            ForEach(0..<max(count, 0), id: \.self) { index in
                RoundedRectangle(cornerRadius: UsoolRadius.xs, style: .continuous)
                    .fill(index < filled ? UsoolColor.Green.s700 : UsoolColor.Border.default)
                    .frame(height: UsoolSpace.scale[2])
            }
        }
        .accessibilityHidden(true)
    }
}

struct TourSkipButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            UsoolText(verbatim: title, style: .bodyS, weight: .bold, color: UsoolColor.Green.s700, alignment: .trailing)
                .padding(.horizontal, UsoolSpace.scale[2])
                .frame(minHeight: TourOverlay<EmptyView>.minimumTargetHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableSurfaceStyle(cornerRadius: UsoolRadius.s))
    }
}
