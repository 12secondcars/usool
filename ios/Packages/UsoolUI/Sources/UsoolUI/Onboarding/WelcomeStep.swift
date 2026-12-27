import SwiftUI
import UsoolDesign

/// The shell of one of the three Welcome steps (PRD §6.1): "Step n of 3" at the top right, an optional heading
/// (title and a short paragraph, step 1 only), the step's own content, then Continue and, after the first step, Back.
/// The content is a slot: the screen fills it from `OptionCard`, `ChipGroup` or `TextArea`. Every word comes from the
/// caller (the String Catalog), including the visible "Step n of 3"; VoiceOver hears the same position from a generic
/// key, so the count is an input and nothing here says "3". Values in, closures out.
///
/// One layout at every text size: a single column that grows downward, so a screen can scroll it. The actions are
/// stacked, Continue first.
public struct WelcomeStep<Content: View>: View {
    static var stepStyle: UsoolFont.Style { .micro }
    static var titleStyle: UsoolFont.Style { .display }
    static var detailStyle: UsoolFont.Style { .body }
    static var stepTraits: AccessibilityTraits { .isStaticText }
    static var titleTraits: AccessibilityTraits { .isHeader }

    /// Back goes to the previous step, so the first step has none.
    static func showsBack(step: Int) -> Bool { step > 1 }

    /// What VoiceOver says for the step indicator, in the environment's locale: "Step 2 of 3".
    static func spokenStep(step: Int, count: Int, locale: Locale) -> String {
        OnboardingStepPosition.spoken(step: step, count: count, locale: locale)
    }

    private let step: Int
    private let stepCount: Int
    private let stepLabel: String
    private let title: String?
    private let detail: String?
    private let continueTitle: String
    private let canContinue: Bool
    private let onContinue: () -> Void
    private let backTitle: String
    private let onBack: () -> Void
    private let content: Content
    @Environment(\.locale) private var locale

    /// - Parameters:
    ///   - step: the 1-based number of this step.
    ///   - stepCount: how many steps there are, from the screen.
    ///   - stepLabel: the visible words, finished ("Step 2 of 3").
    ///   - title: the heading, or `nil` for the steps that have none.
    ///   - detail: the paragraph under the heading, or `nil`.
    ///   - canContinue: `false` while the step has no answer yet; Continue is then disabled and never fires.
    ///   - backTitle: the Back button's words; drawn only after the first step.
    public init(
        step: Int,
        stepCount: Int,
        stepLabel: String,
        title: String?,
        detail: String?,
        continueTitle: String,
        canContinue: Bool = true,
        onContinue: @escaping () -> Void,
        backTitle: String,
        onBack: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.step = step
        self.stepCount = stepCount
        self.stepLabel = stepLabel
        self.title = title
        self.detail = detail
        self.continueTitle = continueTitle
        self.canContinue = canContinue
        self.onContinue = onContinue
        self.backTitle = backTitle
        self.onBack = onBack
        self.content = content()
    }

    func continueTapped() {
        guard canContinue else { return }
        onContinue()
    }

    func backTapped() { onBack() }

    var spokenStepLabel: String { Self.spokenStep(step: step, count: stepCount, locale: locale) }

    public var body: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[10]) {
            UsoolText(verbatim: stepLabel, style: Self.stepStyle, weight: .semibold, color: UsoolColor.Text.muted)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenStepLabel)
                .accessibilityAddTraits(Self.stepTraits)
            if title != nil || detail != nil {
                heading
            }
            content
            actions
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            if let title {
                UsoolText(verbatim: title, style: Self.titleStyle)
                    .accessibilityAddTraits(Self.titleTraits)
            }
            if let detail {
                UsoolText(verbatim: detail, style: Self.detailStyle, color: UsoolColor.Text.secondary)
            }
        }
    }

    private var actions: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            OnboardingActionButton(
                title: continueTitle, variant: .primary, trailingSymbol: "arrow.right", isEnabled: canContinue,
                action: continueTapped
            )
            if Self.showsBack(step: step) {
                OnboardingActionButton(title: backTitle, variant: .secondary, action: backTapped)
            }
        }
    }
}

#if DEBUG
#Preview("Step 1 of 3, starting point") {
    ScrollView {
        WelcomeStep.sample(step: 1).padding(.horizontal, UsoolSpace.scale[11])
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Step 2 of 3, school of law, with Back") {
    ScrollView {
        WelcomeStep.sample(step: 2).padding(.horizontal, UsoolSpace.scale[11])
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Step 3 of 3, intention") {
    ScrollView {
        WelcomeStep.sample(step: 3).padding(.horizontal, UsoolSpace.scale[11])
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Continue disabled") {
    ScrollView {
        WelcomeStep.sample(step: 2, canContinue: false).padding(.horizontal, UsoolSpace.scale[11])
    }
    .background(UsoolColor.Surface.canvas)
}

#Preview("Actions pressed") {
    VStack(spacing: UsoolSpace.scale[5]) {
        OnboardingActionFace(
            title: OnboardingSamples.placeholderContinue, variant: .primary, trailingSymbol: "arrow.right",
            isPressed: true, isEnabled: true
        )
        OnboardingActionFace(
            title: OnboardingSamples.placeholderBack, variant: .secondary, trailingSymbol: nil, isPressed: true,
            isEnabled: true
        )
    }
    .padding(UsoolSpace.scale[11])
    .background(UsoolColor.Surface.canvas)
}

#Preview("Step 1, AX3") {
    ScrollView {
        WelcomeStep.sample(step: 1).padding(.horizontal, UsoolSpace.scale[11])
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("Step 3, AX5") {
    ScrollView {
        WelcomeStep.sample(step: 3).padding(.horizontal, UsoolSpace.scale[11])
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
