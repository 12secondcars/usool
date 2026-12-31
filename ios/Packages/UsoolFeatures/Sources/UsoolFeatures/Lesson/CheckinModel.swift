import Foundation
import Observation
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI

/// One check-in on screen (G3-08, PRD §6.6, frame `Quiz`): the pack's questions driven by `Checkin.reduce`. Each
/// finished attempt is saved with its answers; no score gates anything. The results go on to the reader's next
/// lesson, chosen as Today's Continue chooses it.
@MainActor
@Observable
final class CheckinModel {
    let checkIn: CheckIn
    private(set) var state: Checkin.State
    /// The lesson the results' button opens; nil once every lesson is complete.
    private(set) var nextLesson: Lesson?
    private let store: ContentStore
    private let attempts: CheckinRepository
    private let progress: LessonProgressRepository
    private let startPoint: PathProgress.StartPoint

    init?(
        lessonId: String, store: ContentStore, attempts: CheckinRepository, progress: LessonProgressRepository,
        startPoint: PathProgress.StartPoint
    ) {
        guard let checkIn = store.checkIn(forLesson: lessonId), !checkIn.questions.isEmpty else { return nil }
        self.checkIn = checkIn
        self.store = store
        self.attempts = attempts
        self.progress = progress
        self.startPoint = startPoint
        state = Checkin.State(questions: checkIn.questions.map {
            Checkin.Question(optionCount: $0.options.count, answer: $0.answer)
        })
    }

    var total: Int { state.total }
    var index: Int { state.index }
    var score: Int { state.score }
    var isFinished: Bool { state.isFinished }
    var verdict: Checkin.Verdict? { state.verdict }
    var button: Checkin.PrimaryButton? { state.primaryButton }

    /// The current question from the pack; nil on the results.
    var question: UsoolContent.Question? { state.isFinished ? nil : checkIn.questions[state.index] }

    /// The chosen and the right option once the current question is answered.
    var reveal: (selectedIndex: Int, correctIndex: Int)? {
        guard let picked = state.picked, let question = state.currentQuestion else { return nil }
        return (picked, question.answer)
    }

    func pick(_ option: Int) {
        state = Checkin.reduce(state, .pick(option))
    }

    /// "Next question" or "See results". Reaching the results saves the attempt and finds the next lesson first,
    /// so the results never show without their button's destination.
    func next(at date: Date) async {
        let next = Checkin.reduce(state, .next)
        if next.isFinished, !state.isFinished {
            _ = try? await attempts.record(
                lessonId: checkIn.lessonId, score: next.score, total: next.total, answers: next.answers, at: date
            )
            await loadNext()
        }
        state = next
    }

    func tryAgain() {
        state = Checkin.reduce(state, .tryAgain)
    }

    /// docs/09 §5: the lesson's pass message on 2 or 3 right, the gentle message on 0 or 1.
    func usesPassMessage(score: Int) -> Bool { score >= 2 }

    /// The reader's next lesson: the Continue lesson in their order, from the saved progress.
    func loadNext() async {
        let records = await progress.all()
        let statuses = Dictionary(records.map { record in
            (record.lessonId, PathProgress.LessonStatus(rawValue: record.status.rawValue) ?? .notStarted)
        }) { first, _ in first }
        let stages = store.stages.map { stage in
            PathProgress.Stage(
                id: stage.id,
                lessons: store.lessons(inStage: stage.id).map {
                    PathProgress.Lesson(id: $0.id, isEssential: $0.essential)
                }
            )
        }
        let snapshot = PathProgress.Snapshot(stages: stages, statuses: statuses, startPoint: startPoint)
        nextLesson = PathProgress.continueLesson(snapshot).flatMap(store.lesson(id:))
    }
}

/// The check-in's own words (Content Spec 7.13 and §5); the questions, whys and pass messages are the pack's.
struct CheckinContent {
    let close: String
    let done: String
    let hint: String
    let tryAgain: String
    /// The results button when every lesson is complete (`empty.pathDone.action`).
    let backToToday: String
    private let copy: AppCopy

    init(copy: AppCopy) {
        self.copy = copy
        close = copy("checkin.close")
        done = copy("checkin.done")
        hint = copy("checkin.hint")
        tryAgain = copy("checkin.tryAgain")
        backToToday = copy("empty.pathDone.action")
    }

    func counter(_ number: Int, of total: Int) -> String {
        copy("checkin.counter", ["n": "\(number)", "total": "\(total)"])
    }

    func verdict(_ verdict: Checkin.Verdict) -> String {
        switch verdict {
        case .correct: copy("checkin.correct")
        case .wrong: copy("checkin.wrong")
        }
    }

    func button(_ button: Checkin.PrimaryButton) -> String {
        switch button {
        case .nextQuestion: copy("checkin.nextQuestion")
        case .seeResults: copy("checkin.seeResults")
        }
    }

    func next(title: String) -> String { copy("checkin.next", ["title": title]) }

    func message(passes: Bool, passMessage: String) -> String { passes ? passMessage : copy("checkin.lowScore") }
}
