import Foundation
import UsoolDomain
import UsoolUI

/// Every word Today shows around the pack's lesson and stage text, from the catalog's `today.*` keys (docs/09 §7.4,
/// split at the Home frame's middle dots under H-43 (c)).
struct TodayContent {
    struct DimensionWords: Equatable {
        let name: String
        let sub: String
    }

    let title: String
    let greeting: String
    let replayTour: String
    let circle: String
    let nextPrayerKicker: String
    let noLocation: NextPrayerCard.NoLocation
    let dimensionsTitle: String
    let dhikrKicker: String
    let dhikrSalawat: String
    let essential: String
    private let copy: AppCopy

    init(copy: AppCopy) {
        self.copy = copy
        title = copy("today.title")
        greeting = copy("today.greeting")
        replayTour = copy("today.replayTour")
        circle = copy("today.circle")
        nextPrayerKicker = copy("today.nextPrayerKicker")
        noLocation = NextPrayerCard.NoLocation(
            title: copy("empty.noLocation.title"), message: copy("empty.noLocation.body"),
            primaryTitle: copy("today.noLocation.useLocation"), secondaryTitle: copy("today.noLocation.chooseCity")
        )
        dimensionsTitle = copy("today.dimensionsTitle")
        dhikrKicker = copy("today.dhikrKicker")
        dhikrSalawat = copy("today.dhikrSalawat")
        essential = copy("path.essential")
    }

    func dimension(_ dimension: PathProgress.Dimension) -> DimensionWords {
        DimensionWords(
            name: copy("today.\(dimension.rawValue).name"), sub: copy("today.\(dimension.rawValue).sub")
        )
    }

    /// "Continue · Stage 3 Worship" (Home.dc.html line 67).
    func kicker(for lesson: TodayModel.Continue) -> String {
        let stage = copy("today.continueStage", ["n": String(lesson.stageNumber), "stageTitle": lesson.stageTitle])
        return "\(copy("today.continue")) · \(stage)"
    }

    /// "Lesson 3 of 13 · 9 steps · about 6 min" (line 71); the steps only for lessons that have them.
    func meta(for lesson: TodayModel.Continue) -> String {
        var parts = [copy("today.lessonPosition", ["n": String(lesson.position), "count": String(lesson.count)])]
        if let steps = lesson.steps {
            parts.append(copy("today.steps", ["count": String(steps)]))
        }
        parts.append(copy("today.minutes", ["minutes": String(lesson.minutes)]))
        return parts.joined(separator: " · ")
    }

    /// The counter's label: the part of `today.dhikrA11y` before the count ("Count one blessing"). The counter adds
    /// "3 of 10" itself, so the whole sentence would read the count twice (docs/11, DhikrCounter).
    var dhikrLabel: String {
        let sentence = copy("today.dhikrA11y")
        let label = sentence.components(separatedBy: "{count}").first ?? sentence
        return label.trimmingCharacters(in: CharacterSet(charactersIn: ". ").union(.whitespaces))
    }
}
