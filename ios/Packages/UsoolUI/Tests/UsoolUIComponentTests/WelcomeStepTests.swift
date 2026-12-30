import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("WelcomeStep")
struct WelcomeStepTests {
    typealias Samples = OnboardingSamples

    /// The screen's own padding, shared by the snapshot screens and by the measures of them.
    static func padded(_ view: some View) -> some View {
        view
            .padding(.horizontal, UsoolSpace.scale[11])
            .padding(.vertical, UsoolSpace.scale[10])
    }

    private func screen(_ step: Int, canContinue: Bool = true, startOptionCount: Int = 3) -> some View {
        Self.padded(
            WelcomeStep.sample(
                step: step, canContinue: canContinue, startOptionCount: startOptionCount, fieldStandIn: true
            )
        )
    }

    // Snapshots

    @Test func stepOneStartingPointAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: screen(1), name: "welcomestep_one", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func stepTwoSchoolOfLawWithBackAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: screen(2), name: "welcomestep_two", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func stepThreeIntentionWithBackAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: screen(3), name: "welcomestep_three", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func continueDisabledAtDefaultAndAX3OnBothWidths() {
        assertSnapshot(of: screen(2, canContinue: false), name: "welcomestep_disabled", devices: [.iPhone17, .iPhoneSE])
    }

    @Test func actionsPressedAtDefaultOnBothWidths() {
        assertSnapshot(
            of: VStack(spacing: UsoolSpace.scale[5]) {
                OnboardingActionFace(
                    title: Samples.placeholderContinue, variant: .primary, trailingSymbol: "arrow.right",
                    isPressed: true, isEnabled: true
                )
                OnboardingActionFace(
                    title: Samples.placeholderBack, variant: .secondary, trailingSymbol: nil,
                    isPressed: true, isEnabled: true
                )
            }
            .padding(UsoolSpace.scale[11]),
            name: "welcomestep_pressed", sizes: [.standard], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test(arguments: [1, 2, 3])
    func holdsAtAX5OnBothWidths(step: Int) {
        assertSnapshot(
            // Step 1 lists all three starting points: 2273 pt on 375 pt is under the 8192 px limit (2730 pt at 3x),
            // measured in `stepOneWithAllThreeStartingPointsAtAX5IsUnderTheRenderersLimit`.
            of: screen(step), name: "welcomestep_ax5_\(step)", sizes: [.ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    // Behaviour

    @Test func continueAndBackRunTheirActionsOnce() {
        var continues = 0, backs = 0
        let step = WelcomeStep(
            step: 2, stepCount: Samples.welcomeStepCount, stepLabel: Samples.welcomeStepLabel(2), title: nil,
            detail: nil,
            continueTitle: Samples.placeholderContinue, canContinue: true, onContinue: { continues += 1 },
            backTitle: Samples.placeholderBack, onBack: { backs += 1 }, content: { EmptyView() }
        )
        step.continueTapped()
        #expect((continues, backs) == (1, 0))
        step.backTapped()
        #expect((continues, backs) == (1, 1))
    }

    @Test func aDisabledContinueNeverFires() {
        var continues = 0
        let step = WelcomeStep(
            step: 1, stepCount: Samples.welcomeStepCount, stepLabel: Samples.welcomeStepLabel(1), title: nil,
            detail: nil,
            continueTitle: Samples.placeholderContinue, canContinue: false, onContinue: { continues += 1 },
            backTitle: Samples.placeholderBack, onBack: {}, content: { EmptyView() }
        )
        step.continueTapped()
        #expect(continues == 0)
        // Positive control: the same step enabled does fire.
        let enabled = WelcomeStep(
            step: 1, stepCount: Samples.welcomeStepCount, stepLabel: Samples.welcomeStepLabel(1), title: nil,
            detail: nil,
            continueTitle: Samples.placeholderContinue, canContinue: true, onContinue: { continues += 1 },
            backTitle: Samples.placeholderBack, onBack: {}, content: { EmptyView() }
        )
        enabled.continueTapped()
        #expect(continues == 1)
    }

    @Test func thereIsNoWayBackFromTheFirstStep() {
        #expect(!WelcomeStep<EmptyView>.showsBack(step: 1))
        #expect(WelcomeStep<EmptyView>.showsBack(step: 2))
        #expect(WelcomeStep<EmptyView>.showsBack(step: 3))
    }

    // The same empty step, drawn as step 1 and as step 2: only the back button differs.
    @Test func theBackButtonIsDrawnOnlyAfterTheFirstStep() {
        func bare(_ step: Int) -> WelcomeStep<EmptyView> {
            WelcomeStep(
                step: step, stepCount: Samples.welcomeStepCount, stepLabel: Samples.welcomeStepLabel(step), title: nil,
                detail: nil,
                continueTitle: Samples.placeholderContinue, canContinue: true, onContinue: {},
                backTitle: Samples.placeholderBack, onBack: {}, content: { EmptyView() }
            )
        }
        let first = fittedSize(of: bare(1), width: 375).height
        let second = fittedSize(of: bare(2), width: 375).height
        #expect(second - first >= 44, "step 1 \(first), step 2 \(second)")
        #expect(fittedSize(of: bare(3), width: 375).height == second)
    }

    // Accessibility

    @Test(arguments: [1, 2, 3])
    func voiceOverHearsStepNOfThreeFromAGenericKey(step: Int) {
        let spoken = WelcomeStep<EmptyView>.spokenStep(step: step, count: 3, locale: Locale(identifier: "en"))
        #expect(spoken == "Step \(step) of 3")
    }

    @Test func theSpokenStepFollowsTheCountItIsGiven() {
        #expect(WelcomeStep<EmptyView>.spokenStep(step: 2, count: 5, locale: Locale(identifier: "en")) == "Step 2 of 5")
    }

    @Test func theGenericKeyIsInTheUIPackageCatalog() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.usoolUI)
        #expect(CatalogReader.contains("onboarding.step.position", in: catalog))
        #expect(CatalogReader.value(for: "onboarding.step.position", in: catalog) == "Step %1$lld of %2$lld")
    }

    @Test(arguments: [SnapshotTextSize.standard, .ax3, .ax5])
    func bothActionsAreAtLeast44PointsTall(size: SnapshotTextSize) {
        for variant in [UsoolButton.Variant.primary, .secondary] {
            let fitted = fittedSize(
                of: OnboardingActionFace(
                    title: Samples.placeholderContinue, variant: variant, trailingSymbol: nil, isPressed: false,
                    isEnabled: true
                ),
                width: 375, textSize: size
            )
            #expect(fitted.height >= 44, "\(variant) at \(size): \(fitted)")
        }
        let primary = fittedSize(
            of: OnboardingActionFace(
                title: Samples.placeholderContinue, variant: .primary, trailingSymbol: "arrow.right",
                isPressed: false, isEnabled: true
            ),
            width: 375, textSize: size
        )
        #expect(primary.height >= 56, "\(size): \(primary)")
    }

    // Measured: nothing is cut off, no word is broken, at AX5 on the narrowest phone (WelcomeStepMeasuredTests).

    @Test func theWholeStepGrowsWithTheTextAndNeverOverflowsTheWidthAtAX5() {
        for step in 1...3 {
            let width = 375 - 2 * UsoolSpace.scale[11]
            let small = fittedSize(of: WelcomeStep.sample(step: step), width: width, textSize: .standard)
            let large = fittedSize(of: WelcomeStep.sample(step: step), width: width, textSize: .ax5)
            #expect(large.width <= width + 0.5, "step \(step): \(large)")
            #expect(large.height > small.height, "step \(step): \(small) then \(large)")
        }
    }

    @Test func theTitleAndTheActionsAreEachInsideTheWholeStepsHeightAtAX5() {
        let width = 375 - 2 * UsoolSpace.scale[11]
        let whole = fittedSize(of: WelcomeStep.sample(step: 1), width: width, textSize: .ax5).height
        let title = fittedSize(
            of: UsoolText(
                verbatim: Samples.welcomeTitle, style: WelcomeStep<EmptyView>.titleStyle
            ),
            width: width, textSize: .ax5
        ).height
        let detail = fittedSize(
            of: UsoolText(verbatim: Samples.welcomeBody, style: WelcomeStep<EmptyView>.detailStyle),
            width: width, textSize: .ax5
        ).height
        #expect(whole >= title + detail, "whole \(whole), title \(title), detail \(detail)")
    }

    // Design, read from what is drawn

    @Test func theContinueButtonIsGreen700AndTheBackButtonIsWhiteWithTheDefaultBorder() throws {
        let primary = try #require(
            PixelProbe(
                OnboardingActionFace(
                    title: Samples.placeholderContinue, variant: .primary, trailingSymbol: nil, isPressed: false,
                    isEnabled: true
                )
            )
        )
        let primaryColour = primary.color(x: 8, y: primary.pointSize.height / 2)
        #expect(primaryColour.distance(to: .init(UsoolColor.Green.s700)) <= 2)
        // The Back pill is as wide as its words; sample inside it, above the text.
        let secondary = try #require(
            PixelProbe(
                OnboardingActionFace(
                    title: Samples.placeholderBack, variant: .secondary, trailingSymbol: nil, isPressed: false,
                    isEnabled: true
                )
            )
        )
        let secondaryColour = secondary.color(x: secondary.pointSize.width / 2, y: 4)
        #expect(secondaryColour.distance(to: .init(UsoolColor.Surface.card)) <= 2)
    }

    @Test func aPressedActionIsDimmedTo82Percent() throws {
        func face(pressed: Bool) -> OnboardingActionFace {
            OnboardingActionFace(
                title: Samples.placeholderContinue, variant: .primary, trailingSymbol: nil, isPressed: pressed,
                isEnabled: true
            )
        }
        let resting = try #require(PixelProbe(face(pressed: false)))
        let pressed = try #require(PixelProbe(face(pressed: true)))
        let expected = PixelProbe.RGB(UsoolColor.Green.s700)
            .blended(UsoolMotion.pressOpacity, over: .init(UsoolColor.Surface.canvas))
        let drawn = pressed.color(x: 8, y: pressed.pointSize.height / 2)
        #expect(drawn.distance(to: expected) <= 3, "\(drawn) expected \(expected)")
        #expect(resting.color(x: 8, y: resting.pointSize.height / 2).distance(to: drawn) > 10)
    }

    // The shape the press and focus ring follow is the shape the action is drawn in (a capsule).
    @Test func theActionIsDrawnInTheShapeThePressAndFocusRingFollow() throws {
        let drawn = try #require(
            PixelProbe(
                OnboardingActionFace(
                    title: Samples.placeholderContinue, variant: .primary, trailingSymbol: nil, isPressed: false,
                    isEnabled: true
                ),
                background: .black
            )
        )
        let capsule = Capsule().fill(Color.white).frame(width: drawn.pointSize.width, height: drawn.pointSize.height)
        let ring = try #require(PixelProbe(capsule, background: .black))
        #expect(drawn.cornerDifference(from: ring, cornerSize: 10) <= 4)
        let rounded = RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white)
            .frame(width: drawn.pointSize.width, height: drawn.pointSize.height)
        let other = try #require(PixelProbe(rounded, background: .black))
        #expect(drawn.cornerDifference(from: other, cornerSize: 10) > 40)
    }
}
