#if DEBUG
import SwiftUI
import UsoolDesign

// MARK: - WelcomeStep

/// What a screen puts in a Welcome step's slot, built from the existing components and the approved sample words.
/// Selection lives here in `@State`, the way a screen would hold it; the shell holds none.
struct WelcomeSampleContent: View {
    let step: Int
    /// How many starting points step 1 lists. The snapshots of step 1 at the largest text size on the narrowest
    /// phone list one: all three make the image taller than the renderer can draw (8192 px at 3x).
    var startOptionCount = 3
    /// Snapshots draw the intention field with `TextAreaFace`: a real text field is hosted by UIKit, which the
    /// snapshot renderer paints as a placeholder block. The catalog page and previews use the real field.
    var fieldStandIn = false
    @State private var start = 0
    @State private var school: TagSchool? = .unsure
    @State private var intention = ""

    private typealias Samples = OnboardingSamples

    private static let schools: [TagSchool] = [.hanafi, .maliki, .shafii, .hanbali, .unsure]

    private var schoolNote: String { school == .unsure ? Samples.schoolNoteUnsure : Samples.schoolNoteMaliki }

    var body: some View {
        switch step {
        case 1: startingPoint
        case 2: schoolOfLaw
        default: intentionStep
        }
    }

    private var startingPoint: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            UsoolText(verbatim: Samples.welcomeStartQuestion, style: .bodyS, weight: .bold)
            ForEach(Array(Samples.startOptions.prefix(startOptionCount).enumerated()), id: \.offset) { index, option in
                OptionCard(
                    label: option.label, subLabel: option.sub, isSelected: index == start,
                    action: { start = index }
                )
            }
        }
    }

    private var schoolOfLaw: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            UsoolText(verbatim: Samples.welcomeSchoolQuestion, style: .bodyS, weight: .bold)
            UsoolText(verbatim: Samples.welcomeWhatsThis, style: .caption, weight: .bold, color: UsoolColor.Green.s700)
            ChipGroup(
                options: zip(Self.schools, Samples.schoolChips).map {
                    ChipGroup<TagSchool>.Option(id: $0, label: $1, school: $0)
                },
                selection: school, accessibilityLabel: Samples.welcomeSchoolQuestion, onSelect: { school = $0 }
            )
            UsoolText(verbatim: schoolNote, style: .captionS, color: UsoolColor.Text.muted)
        }
    }

    private var intentionStep: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            UsoolText(verbatim: Samples.welcomeIntention, style: .caption, color: UsoolColor.Green.s900)
                .padding(UsoolSpace.scale[7])
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.greenTint)
                )
            if fieldStandIn {
                TextAreaFace(
                    label: nil, placeholder: Samples.welcomeIntentionPlaceholder, text: $intention,
                    isFocused: false, isEnabled: true
                )
            } else {
                TextArea(
                    accessibilityLabel: Samples.welcomeIntention, placeholder: Samples.welcomeIntentionPlaceholder,
                    text: $intention
                )
            }
            UsoolText(verbatim: Samples.welcomeIntentionPrivacy, style: .captionS, color: UsoolColor.Text.muted)
        }
    }
}

extension WelcomeStep where Content == WelcomeSampleContent {
    /// A Welcome step with the approved sample words. Only step 1 has a heading (PRD §6.1); the last step's
    /// Continue says "Begin the path". The Continue and Back words of the other steps have no approved key yet.
    static func sample(
        step: Int, canContinue: Bool = true, startOptionCount: Int = 3, fieldStandIn: Bool = false
    ) -> WelcomeStep<WelcomeSampleContent> {
        typealias Samples = OnboardingSamples
        return WelcomeStep(
            step: step, stepCount: Samples.welcomeStepCount, stepLabel: Samples.welcomeStepLabel(step),
            title: step == 1 ? Samples.welcomeTitle : nil, detail: step == 1 ? Samples.welcomeBody : nil,
            continueTitle: step == 3 ? Samples.welcomeCta : Samples.placeholderContinue, canContinue: canContinue,
            onContinue: {}, backTitle: Samples.placeholderBack, onBack: {},
            content: {
                WelcomeSampleContent(step: step, startOptionCount: startOptionCount, fieldStandIn: fieldStandIn)
            }
        )
    }
}

struct WelcomeStepCatalogPage: View {
    var body: some View {
        WelcomeStep.sample(step: 1)
        WelcomeStep.sample(step: 2)
        WelcomeStep.sample(step: 3)
        WelcomeStep.sample(step: 2, canContinue: false)
    }
}

// MARK: - TourStartList

extension TourStartList {
    /// The list for one of the three tour profiles, with the approved heading and the lesson titles of the content
    /// pack.
    static func sample(profile index: Int) -> TourStartList {
        let profile = OnboardingSamples.tourProfiles[index]
        return TourStartList(
            heading: profile.startLabel,
            lessons: profile.startTitles.map { TourStartList.Lesson(title: $0, action: {}) }
        )
    }
}

struct TourStartListCatalogPage: View {
    var body: some View {
        TourStartList.sample(profile: 0)
        TourStartList.sample(profile: 1)
        TourStartList.sample(profile: 2)
    }
}

// MARK: - TourOverlay

extension TourStop {
    /// A stop from the generated samples (content/tour.yaml). A stop with no tab has an empty tab name.
    init(_ sample: OnboardingSamples.TourStopSample) {
        self.init(
            kicker: sample.kicker, title: sample.title, body: sample.body, tips: sample.tips,
            highlightedTab: UsoolTab(rawValue: sample.tab)
        )
    }
}

extension TourOverlay where Preview == EmptyView {
    /// The words for Next at a stop: no approved key exists for any of them yet (synthetic samples).
    static func sampleNextTitle(position: Int, count: Int) -> String {
        if position == 1 { return OnboardingSamples.placeholderStartTour }
        return position == count ? OnboardingSamples.placeholderFinish : OnboardingSamples.placeholderNext
    }

    /// A tour overlay for one of the three profiles at a 1-based position, with the sample words. The lesson count
    /// is the one derived from the content pack unless a test or a preview passes another.
    static func sample(
        profile index: Int,
        position: Int,
        lessonCount: Int = OnboardingSamples.lessonCount,
        interactiveTabs: Bool = false,
        onBack: @escaping () -> Void = {},
        onNext: @escaping () -> Void = {}
    ) -> TourOverlay<EmptyView> {
        let stops = OnboardingSamples.tourProfiles[index].stops
        return TourOverlay(
            stop: TourStop(stops[position - 1]), position: position, count: stops.count, lessonCount: lessonCount,
            header: OnboardingSamples.tourHeader(position: position, count: stops.count),
            skipTitle: OnboardingSamples.placeholderSkip, onSkip: {}, backTitle: OnboardingSamples.placeholderBack,
            onBack: onBack, nextTitle: sampleNextTitle(position: position, count: stops.count), onNext: onNext,
            onSelectTab: interactiveTabs ? { _ in } : nil
        )
    }
}

/// The last stop as a screen builds it: the overlay with the start list in its preview slot.
struct TourOverlayFinishSample: View {
    let profile: Int
    var lessonCount = OnboardingSamples.lessonCount

    var body: some View {
        let stops = OnboardingSamples.tourProfiles[profile].stops
        TourOverlay(
            stop: TourStop(stops[stops.count - 1]), position: stops.count, count: stops.count,
            lessonCount: lessonCount,
            header: OnboardingSamples.tourHeader(position: stops.count, count: stops.count),
            skipTitle: OnboardingSamples.placeholderSkip, onSkip: {}, backTitle: OnboardingSamples.placeholderBack,
            onBack: {}, nextTitle: OnboardingSamples.placeholderFinish, onNext: {},
            preview: { TourStartList.sample(profile: profile) }
        )
    }
}

struct TourOverlayCatalogPage: View {
    @State private var position = 1
    private let stopCount = OnboardingSamples.tourProfiles[0].stops.count

    var body: some View {
        TourOverlay.sample(
            profile: 0, position: position, interactiveTabs: true,
            onBack: { position = max(position - 1, 1) }, onNext: { position = min(position + 1, stopCount) }
        )
        TourOverlay.sample(profile: 1, position: 3)
        TourOverlay.sample(profile: 2, position: 3)
        TourOverlayFinishSample(profile: 0)
    }
}
#endif
