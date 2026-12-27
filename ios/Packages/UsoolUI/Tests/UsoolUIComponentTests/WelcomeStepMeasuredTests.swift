import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
extension WelcomeStepTests {
    private struct TextRole {
        let name: String
        let texts: [String]
        let style: UsoolFont.Style
        let weight: UsoolFonts.SansWeight?
    }

    private var available: CGFloat { 375 - 2 * UsoolSpace.scale[11] }

    private func widthOfCard(label: String, sub: String?, textSize: SnapshotTextSize) -> CGFloat {
        fittedSize(
            of: OptionCardFace(label: label, subLabel: sub, isSelected: false, isPressed: false, isEnabled: true)
                .fixedSize(),
            width: 4000, textSize: textSize
        ).width
    }

    /// Every string the three steps show (the step 1 snapshot at AX5 lists one starting point, so the other two
    /// are measured here): the widest word of each, in the style it is drawn in, against the room it has at AX5 on
    /// 375 pt. A text in a card or a callout has the room less that container's insets.
    @Test func noWordOfAnyTextTheStepsShowIsBrokenAtAX5On375() {
        let roles = [
            TextRole(
                name: "title", texts: [Samples.welcomeTitle], style: WelcomeStep<EmptyView>.titleStyle, weight: nil
            ),
            TextRole(
                name: "paragraph", texts: [Samples.welcomeBody], style: WelcomeStep<EmptyView>.detailStyle,
                weight: nil
            ),
            TextRole(name: "start question", texts: [Samples.welcomeStartQuestion], style: .bodyS, weight: .bold),
            TextRole(name: "school question", texts: [Samples.welcomeSchoolQuestion], style: .bodyS, weight: .bold),
            TextRole(name: "what's this", texts: [Samples.welcomeWhatsThis], style: .caption, weight: .bold),
            TextRole(
                name: "school notes", texts: [Samples.schoolNoteUnsure, Samples.schoolNoteMaliki], style: .captionS,
                weight: nil
            ),
            TextRole(name: "privacy line", texts: [Samples.welcomeIntentionPrivacy], style: .captionS, weight: nil),
            TextRole(
                name: "step label", texts: [Samples.welcomeStepLabel(1)], style: WelcomeStep<EmptyView>.stepStyle,
                weight: .semibold
            ),
        ]
        for role in roles {
            let widest = OnboardingMeasure.widest(
                of: role.texts, style: role.style, weight: role.weight, textSize: .ax5
            )
            #expect(widest.width <= available, "\(role.name) word \(widest.word) is \(widest.width) of \(available)")
        }
        // The intention callout is padded by scale[7] on each side.
        let callout = OnboardingMeasure.widest(
            of: [Samples.welcomeIntention], style: .caption, weight: nil, textSize: .ax5
        )
        let room = available - 2 * UsoolSpace.scale[7]
        #expect(callout.width <= room, "intention word \(callout.word) is \(callout.width) of \(room)")
        // The intention placeholder is drawn inside the text box: its padding and 1 pt border on each side.
        let border: CGFloat = 1
        let placeholder = OnboardingMeasure.widest(
            of: [Samples.welcomeIntentionPlaceholder], style: .bodyS, weight: nil, textSize: .ax5
        )
        let fieldRoom = available - 2 * (TextAreaMetrics.padding + border)
        #expect(
            placeholder.width <= fieldRoom,
            "intention placeholder word \(placeholder.word) is \(placeholder.width) of \(fieldRoom)"
        )
        // Positive control: the measure sees a real difference between a narrow room and a wide one.
        let title = OnboardingMeasure.widest(
            of: [Samples.welcomeTitle], style: WelcomeStep<EmptyView>.titleStyle, weight: nil, textSize: .ax5
        )
        #expect(title.width > 200)
    }

    /// All three starting points, label and sub label, as the card draws them (its natural width holding one word),
    /// and the five school names as chips.
    @Test func noWordOfAStartingPointOrASchoolNameIsBrokenAtAX5On375() {
        for option in Samples.startOptions {
            for word in OnboardingMeasure.words(option.label) {
                let needed = widthOfCard(label: word, sub: nil, textSize: .ax5)
                #expect(needed <= available, "label word \(word) of \(option.label) needs \(needed)")
            }
            for word in OnboardingMeasure.words(option.sub) {
                let needed = widthOfCard(label: "I", sub: word, textSize: .ax5)
                #expect(needed <= available, "sub word \(word) of \(option.sub) needs \(needed)")
            }
        }
        for name in Samples.schoolChips {
            let needed = fittedSize(
                of: ChipFace(label: name, school: nil, isSelected: false, isPressed: false, isEnabled: true)
                    .fixedSize(),
                width: 4000, textSize: .ax5
            ).width
            #expect(needed <= available, "chip \(name) needs \(needed) of \(available)")
        }
        // Positive control: a whole label on one line is wider than the room, so the check can fail.
        let whole = widthOfCard(label: Samples.startOptions[0].label, sub: nil, textSize: .ax5)
        #expect(whole > available, "the unbroken label fits, so the measure cannot tell: \(whole)")
    }

    /// The renderer cannot write an image taller than 8192 px (2730 pt at 3x). Step 1 with all three starting points,
    /// at AX5, as the snapshot draws it (the screen's own padding), is measured on both widths against that limit.
    @Test(arguments: SnapshotDevice.allCases)
    func stepOneWithAllThreeStartingPointsAtAX5IsUnderTheRenderersLimit(device: SnapshotDevice) {
        let limit = 8192 / SnapshotSettings.scale
        let height = fittedSize(
            of: WelcomeStep.sample(step: 1, startOptionCount: 3, fieldStandIn: true)
                .padding(.horizontal, UsoolSpace.scale[11]).padding(.vertical, UsoolSpace.scale[10]),
            width: device.width, textSize: .ax5
        ).height
        #expect(height < limit, "step 1 at \(device.width) pt is \(height) pt, limit \(limit)")
        #expect(height > 1000, "the measure sees a tall view: \(height)")
    }
}
