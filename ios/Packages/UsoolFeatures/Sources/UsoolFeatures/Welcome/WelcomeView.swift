import SwiftUI
import UsoolContent
import UsoolDomain
import UsoolUI

/// Welcome (PRD §6.1, frame `Main`): one step per screen, the header above each. "What's this?" opens the lesson on
/// the schools of law (the pack's `schools` template) in a sheet. Finishing hands the answers to `onFinish`, which
/// saves them and moves on to the tour.
struct WelcomeView: View {
    private let content: WelcomeContent
    private let store: ContentStore
    private let onFinish: (WelcomeModel) -> Void
    @State private var model: WelcomeModel
    @State private var showsSchoolsLesson = false

    init(
        content: WelcomeContent, store: ContentStore, model: WelcomeModel,
        onFinish: @escaping (WelcomeModel) -> Void
    ) {
        self.content = content
        self.store = store
        self.onFinish = onFinish
        _model = State(initialValue: model)
    }

    /// The lesson "What's this?" opens, found by its template so no lesson id is written here.
    private var schoolsLesson: Lesson? { store.lessons.first { $0.template == .schools } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[10]) {
                WelcomeHeader(
                    wordmark: content.wordmark, bismillah: content.bismillah, meaning: content.bismillahMeaning
                )
                WelcomeStep(
                    step: model.step, stepCount: WelcomeModel.stepCount, stepLabel: content.stepLabel(model.step),
                    title: model.step == 1 ? content.title : nil, detail: model.step == 1 ? content.body : nil,
                    continueTitle: model.isLastStep ? content.cta : content.next, onContinue: continueTapped,
                    backTitle: content.back, onBack: model.back
                ) {
                    stepContent
                }
            }
            .padding(.horizontal, UsoolSpace.scale[11])
            .padding(.vertical, UsoolSpace.scale[10])
        }
        .scrollDismissesKeyboard(.interactively)
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .sheet(isPresented: $showsSchoolsLesson) {
            if let schoolsLesson {
                ScrollView {
                    LessonRenderer(
                        lesson: schoolsLesson, context: LessonContext(store: store, lesson: schoolsLesson),
                        settings: LessonRenderSettings()
                    ) { _ in EmptyView() }
                }
                .background(UsoolColor.Surface.canvas.ignoresSafeArea())
                .presentationDragIndicator(.visible)
            }
        }
    }

    private func continueTapped() {
        if model.isLastStep {
            onFinish(model)
        } else {
            model.next()
        }
    }

    @ViewBuilder private var stepContent: some View {
        switch model.step {
        case 1: startingPoint
        case 2: schoolOfLaw
        default: intention
        }
    }

    private var startingPoint: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            UsoolText(verbatim: content.startQuestion, style: .bodyS, weight: .bold)
                .accessibilityAddTraits(.isHeader)
            ForEach(content.startOptions) { option in
                OptionCard(
                    label: option.label, subLabel: option.sub, isSelected: option.id == model.startPoint,
                    action: { model.startPoint = option.id }
                )
            }
        }
    }

    private var schoolOfLaw: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[5]) {
            UsoolText(verbatim: content.schoolQuestion, style: .bodyS, weight: .bold)
                .accessibilityAddTraits(.isHeader)
            if schoolsLesson != nil {
                Button { showsSchoolsLesson = true } label: {
                    UsoolText(verbatim: content.whatsThis, style: .caption, weight: .bold, color: UsoolColor.Green.s700)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ChipGroup(
                options: content.schools.map {
                    ChipGroup<SchoolOfLaw>.Option(id: $0.id, label: $0.label, school: $0.id.tag)
                },
                selection: model.school, accessibilityLabel: content.schoolQuestion, onSelect: { model.school = $0 }
            )
            UsoolText(verbatim: content.schoolNote(for: model.school), style: .captionS, color: UsoolColor.Text.muted)
        }
    }

    private var intention: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
            UsoolText(verbatim: content.intention, style: .caption, color: UsoolColor.Green.s900)
                .padding(UsoolSpace.scale[7])
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Surface.greenTint)
                )
            TextArea(
                accessibilityLabel: content.intention, placeholder: content.intentionPlaceholder,
                text: $model.intention
            )
            UsoolText(verbatim: content.intentionPrivacy, style: .captionS, color: UsoolColor.Text.muted)
        }
    }
}

extension SchoolOfLaw {
    /// The chip colour for each school (03 §2.3).
    var tag: TagSchool {
        switch self {
        case .hanafi: .hanafi
        case .maliki: .maliki
        case .shafii: .shafii
        case .hanbali: .hanbali
        case .unsure: .unsure
        }
    }
}
