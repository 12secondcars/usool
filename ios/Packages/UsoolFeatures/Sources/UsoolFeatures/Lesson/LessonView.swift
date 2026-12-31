import SwiftUI
import UsoolPlatform
import UsoolUI

/// A lesson (G3-07, PRD §6.5, frame `Lesson` and the lesson frames): the top bar with the lesson's place in its
/// stage, then `LessonRenderer` (header, blocks, key points, words, Reflect, the final button). The school footer is
/// part of each lesson's own text in the pack. Progress is saved when the lesson opens and as blocks scroll past; the
/// note is saved a second after typing stops and when the lesson closes.
struct LessonView: View {
    @State private var model: LessonModel
    private let now: () -> Date
    private let biometrics: any Biometrics
    private let unlockReason: String
    private let onExit: (LessonExit) -> Void

    init(
        model: LessonModel, now: @escaping () -> Date, biometrics: any Biometrics, unlockReason: String,
        onExit: @escaping (LessonExit) -> Void
    ) {
        _model = State(initialValue: model)
        self.now = now
        self.biometrics = biometrics
        self.unlockReason = unlockReason
        self.onExit = onExit
    }

    var body: some View {
        ScrollView {
            LessonRenderer(
                lesson: model.lesson, context: model.context, settings: model.settings, actions: actions,
                reflectNote: $model.note, isNoteLocked: model.noteLock != .hidden && model.noteLock != .unlocked
            )
        }
        .accessibilityIdentifier("lesson.\(model.lesson.id)")
        .safeAreaInset(edge: .top, spacing: 0) {
            LessonTopBar(position: model.context.lessonNumber, count: model.context.lessonCount) {
                onExit(.back)
            }
            .background(UsoolColor.Surface.canvas)
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .task { await model.open(at: now()) }
        .task(id: model.note) {
            guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            await model.saveNote(at: now())
        }
        .onDisappear { Task { await model.saveNote(at: now()) } }
    }

    private var actions: LessonRenderActions {
        LessonRenderActions(
            openLink: { link in model.exit(for: link).map(onExit) },
            openWord: { id in model.exit(forWord: id).map(onExit) },
            continueTapped: { Task { onExit(await model.finish(at: now())) } },
            previousTapped: { model.previousExit.map(onExit) },
            blockReached: { id in Task { await model.reached(id) } },
            unlockNote: { Task { await model.unlock(with: biometrics, reason: unlockReason) } }
        )
    }
}
