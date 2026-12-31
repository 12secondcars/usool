import Foundation
import Observation
import UsoolContent
import UsoolPlatform
import UsoolUI

/// One step of a guide lesson in guide mode, from the pack.
struct GuideStep: Equatable {
    let number: Int
    let title: String
    let count: String?
    let level: StepLevel?
    let text: String

    /// The steps of a `guide` lesson (wudu 3.3, ghusl 3.4), in order. Other templates have none: the prayer has
    /// its own large steps (G3-10).
    static func steps(of lesson: Lesson) -> [GuideStep] {
        guard lesson.template == .guide else { return [] }
        return lesson.blocks.flatMap { block -> [GuideStep] in
            guard case let .steps(steps) = block else { return [] }
            return steps.steps.map { step in
                GuideStep(
                    number: step.number, title: step.title, count: step.count,
                    level: step.tag.map { $0 == .essential ? .essential : .recommended }, text: step.body
                )
            }
        }
    }
}

/// Guide mode (G3-09, PRD 6.7, "Step through it"): a guide lesson's steps one per screen, for use at the sink. The
/// screen stays awake from `begin()` until `end()` or until the model goes, and is then put back as it was.
@MainActor
@Observable
final class GuideModel {
    let steps: [GuideStep]
    private(set) var index = 0
    @ObservationIgnored private let timer: any IdleTimerControlling
    @ObservationIgnored private var hold: IdleTimerHold?

    init(steps: [GuideStep], timer: any IdleTimerControlling) {
        self.steps = steps
        self.timer = timer
    }

    var isFirst: Bool { index == 0 }
    var isLast: Bool { index >= steps.count - 1 }
    /// "Step n of count", one-based.
    var position: (number: Int, count: Int) { (index + 1, steps.count) }

    func next() { index = min(index + 1, max(steps.count - 1, 0)) }
    func previous() { index = max(index - 1, 0) }

    /// Swiping the pages sets the step directly.
    func show(_ step: Int) {
        guard steps.indices.contains(step) else { return }
        index = step
    }

    func begin() {
        guard hold == nil else { return }
        hold = timer.holding(.guideMode)
    }

    func end() {
        hold?.end()
        hold = nil
    }
}

/// Guide mode's words (Content Spec 7.14).
struct GuideContent {
    let start: String
    let next: String
    let previous: String
    let finish: String
    let close: String
    private let copy: AppCopy

    init(copy: AppCopy) {
        self.copy = copy
        start = copy("guide.start")
        next = copy("guide.next")
        previous = copy("guide.previous")
        finish = copy("guide.finish")
        close = copy("guide.close")
    }

    func position(_ number: Int, of count: Int) -> String {
        copy("guide.position", ["n": "\(number)", "count": "\(count)"])
    }
}
