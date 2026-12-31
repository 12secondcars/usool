import SwiftUI
import UsoolUI

/// Large steps (G3-10, PRD 6.8): the prayer's twelve steps one per screen over everything, with no tab bar and the
/// screen kept awake. Tap anywhere for the next step; "Next step" and "Previous step" do the same for anyone who
/// prefers buttons or uses VoiceOver, and "Done" on the last step finishes. Close goes back to the walkthrough.
struct LargeStepsView: View {
    @State private var model: GuideModel<LargeStep>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let content: LargeStepsContent
    private let guide: GuideContent
    private let showArabic: Bool
    private let onClose: () -> Void
    private let onFinish: () -> Void

    init(
        model: GuideModel<LargeStep>, content: LargeStepsContent, guide: GuideContent, showArabic: Bool,
        onClose: @escaping () -> Void, onFinish: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.content = content
        self.guide = guide
        self.showArabic = showArabic
        self.onClose = onClose
        self.onFinish = onFinish
    }

    var body: some View {
        ScrollView {
            if model.steps.indices.contains(model.index) {
                let step = model.steps[model.index]
                LargeStepPage(
                    label: step.label, title: step.title, text: step.text, phrases: step.phrases,
                    showArabic: showArabic
                )
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.vertical, UsoolSpace.scale[8])
                .id(model.index)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: advance)
        .accessibilityIdentifier("largeSteps")
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .onAppear { model.begin() }
        .onDisappear { model.end() }
    }

    private var topBar: some View {
        HStack {
            IconButton(systemName: "xmark", accessibilityLabel: "\(content.close)", style: .muted, action: onClose)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[4])
        .background(UsoolColor.Surface.canvas)
    }

    private var buttons: some View {
        VStack(spacing: UsoolSpace.scale[4]) {
            UsoolText(
                verbatim: content.hint, style: .bodyS, color: UsoolColor.Text.muted, alignment: .center
            )
            .frame(maxWidth: .infinity)
            UsoolButton("\(model.isLast ? guide.finish : guide.next)", width: .fill, action: advance)
            UsoolButton("\(guide.previous)", variant: .secondary, width: .fill, isEnabled: !model.isFirst) {
                move(model.previous)
            }
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[6])
        .background(UsoolColor.Surface.canvas)
    }

    private func advance() {
        if model.isLast {
            onFinish()
        } else {
            move(model.next)
        }
    }

    private func move(_ step: () -> Void) {
        if reduceMotion {
            step()
        } else {
            withAnimation(.easeInOut(duration: 0.25)) { step() }
        }
    }
}
