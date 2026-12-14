import SwiftUI
import UsoolDesign

/// "Lesson complete" with a tick, shown briefly when a lesson is finished. New in the app (not in the prototype).
/// The screen decides when it is on screen (`if`) and for how long; the toast owns how it arrives: it slides up and
/// fades in, or, with Reduce Motion on, appears in place with no movement (QA §4.4). It is announced to VoiceOver as
/// it appears. The tick is decoration. Calm copy only: no score, no streak.
public struct LessonCompleteToast: View {
    /// How the toast arrives. A pure choice, so a test can prove it for each Reduce Motion setting.
    enum Appearance: Equatable {
        case slideAndFade, instant
    }

    static var textColor: Color { UsoolColor.Text.onDark }
    static var fillColor: Color { UsoolColor.Brand.black }
    static var tickColor: Color { UsoolColor.Green.s900 }
    static var tickFillColor: Color { UsoolColor.Brand.gold }
    static var traits: AccessibilityTraits { .isStaticText }

    static func appearance(reduceMotion: Bool) -> Appearance {
        reduceMotion ? .instant : .slideAndFade
    }

    static func transition(reduceMotion: Bool) -> AnyTransition {
        switch appearance(reduceMotion: reduceMotion) {
        case .slideAndFade: .move(edge: .bottom).combined(with: .opacity)
        case .instant: .identity
        }
    }

    /// The animation the screen should wrap the show and hide in; none when Reduce Motion is on.
    static func animation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: UsoolMotion.base)
    }

    private let message: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The standard copy, from the String Catalog.
    public init() {
        self.message = String(localized: "Lesson complete", bundle: .module)
    }

    /// Copy chosen by the caller (already a finished, localised string).
    public init(message: String) {
        self.message = message
    }

    var announcement: String { message }
    var spokenLabel: String { message }

    public var body: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            LessonCompleteTick()
            UsoolText(verbatim: message, style: .bodyS, weight: .bold, color: Self.textColor)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, UsoolSpace.scale[8])
        .padding(.vertical, UsoolSpace.scale[6])
        .background(RoundedRectangle(cornerRadius: UsoolRadius.xl, style: .continuous).fill(Self.fillColor))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityAddTraits(Self.traits)
        .transition(Self.transition(reduceMotion: reduceMotion))
        .onAppear { AccessibilityNotification.Announcement(announcement).post() }
    }
}

private struct LessonCompleteTick: View {
    @ScaledMetric(relativeTo: .body) private var diameter = UsoolSpace.scale[12]

    var body: some View {
        Image(systemName: "checkmark")
            .imageScale(.small)
            .fontWeight(.heavy)
            .foregroundStyle(LessonCompleteToast.tickColor)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(LessonCompleteToast.tickFillColor))
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Standard copy") {
    LessonCompleteToast()
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Longer copy, wraps") {
    LessonCompleteToast(message: "Lesson complete. Well done, and may God accept it from you.")
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    LessonCompleteToast()
        .padding(22)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Shown and hidden by the screen") {
    LessonCompleteToastHostPreview()
}

private struct LessonCompleteToastHostPreview: View {
    @State private var isShowing = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack {
            Spacer()
            if isShowing {
                LessonCompleteToast().padding(22)
            }
            Button(isShowing ? "Hide" : "Show") {
                withAnimation(LessonCompleteToast.animation(reduceMotion: reduceMotion)) { isShowing.toggle() }
            }
            .padding(22)
        }
        .background(UsoolColor.Surface.canvas)
    }
}
#endif
