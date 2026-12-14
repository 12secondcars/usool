import Accessibility
import SwiftUI
import UsoolDesign

/// A short message with a tick, shown briefly when a lesson is finished. New in the app (not in the prototype).
/// The screen decides when it is on screen (`if`) and for how long; the toast owns how it arrives: it slides up and
/// fades in, or, with Reduce Motion on, appears in place with no movement (QA §4.4). It is announced to VoiceOver as
/// it appears, at high priority so a finished lesson is heard even if VoiceOver is mid-sentence. The tick is
/// decoration and, at accessibility sizes, sits above the text (03 §8). The text comes from the caller: there is no
/// default, because "Lesson complete" has no approved key yet. Calm copy only: no score, no streak.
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
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameter message: the toast's text, already finished and localised by the caller.
    public init(message: String) {
        self.message = message
    }

    /// What VoiceOver is told when the toast appears: the same words, at high priority
    /// (`AttributeScopes.Accessibility.AccessibilityAttributes.accessibilitySpeechAnnouncementPriority`, iOS 17).
    var announcement: AttributedString {
        var text = AttributedString(message)
        text.accessibilitySpeechAnnouncementPriority = .high
        return text
    }

    var spokenLabel: String { message }

    public var body: some View {
        let text = UsoolText(verbatim: message, style: .bodyS, weight: .bold, color: Self.textColor)
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                    LessonCompleteTick()
                    text.frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                HStack(spacing: UsoolSpace.scale[6]) {
                    LessonCompleteTick()
                    text.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, UsoolSpace.scale[8])
        .padding(.vertical, UsoolSpace.scale[6])
        .frame(maxWidth: .infinity, alignment: .leading)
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
/// Preview text only. "Lesson complete" has no approved key yet, so these two words are all a sample uses.
private let sampleMessage = "Lesson complete"

#Preview("Sample text") {
    LessonCompleteToast(message: sampleMessage)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX3, tick above the text") {
    LessonCompleteToast(message: sampleMessage)
        .padding(22)
        .background(UsoolColor.Surface.canvas)
        .dynamicTypeSize(.accessibility3)
}

#Preview("AX5, tick above the text") {
    ScrollView {
        LessonCompleteToast(message: sampleMessage)
            .padding(22)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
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
                LessonCompleteToast(message: sampleMessage).padding(22)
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
