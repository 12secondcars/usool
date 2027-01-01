import SwiftUI
import UsoolUI

/// Guide mode (G3-09, PRD 6.7): a guide lesson's steps one per screen at reading distance, shown over the lesson
/// with no tab bar and the screen kept awake. Close and "Step n of count" on top; the step (`GuideStepPage`), which
/// can also be swiped; "Next step" ("Done" on the last step) and "Previous step" below. A new screen with no frame,
/// laid out as Josh approved on 31 Dec 2026 (PRD §9).
struct GuideModeView: View {
    @State private var model: GuideModel<GuideStep>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let content: GuideContent
    private let onClose: () -> Void
    private let onFinish: () -> Void

    /// - Parameters:
    ///   - onClose: the close button, before the end.
    ///   - onFinish: Finish on the last step; closes too. Defaults to `onClose`.
    init(
        model: GuideModel<GuideStep>, content: GuideContent, onClose: @escaping () -> Void,
        onFinish: (() -> Void)? = nil
    ) {
        _model = State(initialValue: model)
        self.content = content
        self.onClose = onClose
        self.onFinish = onFinish ?? onClose
    }

    var body: some View {
        TabView(selection: Binding(get: { model.index }, set: model.show)) {
            ForEach(Array(model.steps.enumerated()), id: \.offset) { index, step in
                ScrollView {
                    GuideStepPage(
                        number: step.number, title: step.title, count: step.count, level: step.level,
                        text: step.text
                    )
                    .padding(.horizontal, UsoolSpace.scale[10])
                    .padding(.vertical, UsoolSpace.scale[8])
                }
                .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .accessibilityIdentifier("guideMode")
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .onAppear { model.begin() }
        .onDisappear { model.end() }
    }

    private var topBar: some View {
        HStack(spacing: UsoolSpace.scale[6]) {
            IconButton(systemName: "xmark", accessibilityLabel: "\(content.close)", style: .muted, action: onClose)
            Spacer(minLength: 0)
            UsoolText(
                verbatim: content.position(model.position.number, of: model.position.count), style: .caption,
                weight: .bold, color: UsoolColor.Text.muted
            )
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[4])
        .background(UsoolColor.Surface.canvas)
    }

    private var buttons: some View {
        // Stacked full width, so neither button's words are cut off as the text grows.
        VStack(spacing: UsoolSpace.scale[4]) { nextButton; previousButton }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[6])
        .background(UsoolColor.Surface.canvas)
    }

    private var previousButton: some View {
        UsoolButton("\(content.previous)", variant: .secondary, width: .fill, isEnabled: !model.isFirst) {
            move(model.previous)
        }
    }

    @ViewBuilder private var nextButton: some View {
        if model.isLast {
            UsoolButton("\(content.finish)", width: .fill, action: onFinish)
        } else {
            UsoolButton("\(content.next)", width: .fill) { move(model.next) }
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
