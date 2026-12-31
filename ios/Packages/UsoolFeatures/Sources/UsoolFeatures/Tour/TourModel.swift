import Foundation
import Observation
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI

/// The quick tour's state (PRD §6.2): the profile for the starting point, its stops with every placeholder filled
/// from the pack, the stop on screen and the profile's three start lessons. No tour text or count is written here.
@MainActor
@Observable
final class TourModel {
    struct StartLesson: Equatable, Identifiable {
        let id: String
        let title: String
    }

    let profile: TourProfile
    let stops: [UsoolUI.TourStop]
    let lessonCount: Int
    /// The profile's start lessons, each under the lesson's own title (H-40 (q): the lesson files win over the
    /// tour's wording, as in the G2 previews).
    let startLessons: [StartLesson]
    private(set) var position = 1

    init(store: ContentStore, startPoint: PathProgress.StartPoint?) {
        let tour = store.tour
        let profile = Tour.profile(for: startPoint, in: tour.profiles) { $0.id.rawValue } ?? tour.profiles[0]
        let lessonCount = store.lessons.count
        func fill(_ text: String) -> String {
            Tour.resolve(text, lessonCount: lessonCount) { profile.field($0) }
        }
        self.profile = profile
        self.lessonCount = lessonCount
        stops = tour.stops.map { stop in
            UsoolUI.TourStop(
                kicker: fill(stop.kicker), title: fill(stop.title), body: fill(stop.body), tips: stop.tips.map(fill),
                highlightedTab: UsoolTab(rawValue: stop.tab)
            )
        }
        startLessons = profile.starts.compactMap { start in
            guard let id = Tour.lessonId(fromRoute: start.route), let lesson = store.lesson(id: id) else { return nil }
            return StartLesson(id: id, title: lesson.title)
        }
    }

    var count: Int { stops.count }
    var stop: UsoolUI.TourStop { stops[position - 1] }
    var isLast: Bool { position == count }
    var isFirst: Bool { position == 1 }

    func next() {
        guard position < count else { return }
        position += 1
    }

    func back() {
        guard position > 1 else { return }
        position -= 1
    }

    /// A tab in the strip was tapped: go to the stop that points at it.
    func jump(to tab: UsoolTab) {
        guard let index = stops.firstIndex(where: { $0.highlightedTab == tab }) else { return }
        position = index + 1
    }

    /// The profile with the tour marked done, whether it was finished or skipped.
    nonisolated static func finished(_ profile: ProfileRecord, at date: Date) -> ProfileRecord {
        var record = profile
        record.tourCompletedAt = date
        return record
    }
}

extension TourProfile {
    /// The text fields the stops can name in `{profile.<name>}`, by that name.
    private static var textFields: [String: KeyPath<TourProfile, String>] { [
        "introKicker": \.introKicker, "introTag": \.introTag, "introBody": \.introBody,
        "contKicker": \.contKicker, "contTitle": \.contTitle, "stageNum": \.stageNum, "stageTitle": \.stageTitle,
        "row1": \.row1, "row2": \.row2, "pathTip": \.pathTip, "finishBody": \.finishBody, "startLabel": \.startLabel,
    ] }

    func field(_ name: String) -> String? {
        Self.textFields[name].map { self[keyPath: $0] }
    }
}
