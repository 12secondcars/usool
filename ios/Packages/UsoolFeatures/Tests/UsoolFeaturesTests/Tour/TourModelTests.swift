import Foundation
import Testing
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI
@testable import UsoolFeatures

// G3-04: the quick tour (PRD §6.2). Stops, tips and profiles come from content/tour.yaml through the pack; every
// count is derived.

@MainActor
@Suite("TourModel")
struct TourModelTests {
    private static let date = Date(timeIntervalSince1970: 1_796_000_000)

    private func model(_ start: PathProgress.StartPoint? = .new) throws -> TourModel {
        TourModel(store: try PackFixture.store(), startPoint: start)
    }

    @Test func eachStartingPointGetsItsOwnProfile() throws {
        for start in PathProgress.StartPoint.allCases {
            #expect(try model(start).profile.id.rawValue == start.rawValue)
        }
        #expect(try model(nil).profile.id.rawValue == PathProgress.StartPoint.new.rawValue)
    }

    @Test func theStopsAreThePacksInOrderWithEveryPlaceholderFilled() throws {
        let store = try PackFixture.store()
        let model = TourModel(store: store, startPoint: .months)
        #expect(model.count == store.tour.stops.count)
        for stop in model.stops {
            for text in [stop.kicker, stop.title, stop.body] + stop.tips {
                #expect(!text.contains("{"), "unfilled placeholder in \(text)")
            }
        }
        let path = try #require(model.stops.first { $0.highlightedTab == .path })
        #expect(path.body.contains("\(store.lessons.count) lessons"), "the lesson count is the pack's")
        #expect(model.stops.first?.kicker == model.profile.introKicker)
        #expect(model.stops.first?.body == model.profile.introBody)
    }

    @Test func nextAndBackMoveOneStopAndStopAtTheEnds() throws {
        let model = try model()
        #expect(model.position == 1)
        model.back()
        #expect(model.position == 1)
        for _ in 1..<model.count { model.next() }
        #expect(model.position == model.count)
        #expect(model.isLast)
        model.next()
        #expect(model.position == model.count)
        model.back()
        #expect(model.position == model.count - 1)
    }

    @Test func tappingATabJumpsToItsStop() throws {
        let model = try model()
        model.jump(to: .words)
        #expect(model.stop.highlightedTab == .words)
        model.jump(to: .today)
        #expect(model.stop.highlightedTab == .today)
    }

    @Test func theStartLessonsAreTheProfilesInOrderWithTheLessonsOwnTitles() throws {
        let store = try PackFixture.store()
        for start in PathProgress.StartPoint.allCases {
            let model = TourModel(store: store, startPoint: start)
            let ids = model.profile.starts.compactMap { Tour.lessonId(fromRoute: $0.route) }
            #expect(model.startLessons.map(\.id) == ids)
            #expect(model.startLessons.map(\.title) == ids.compactMap { store.lesson(id: $0)?.title })
            #expect(model.startLessons.count == 3)
        }
    }

    @Test func finishingSetsTourCompletedAtAndKeepsTheRest() throws {
        let earlier = Date(timeIntervalSince1970: 1_700_000_000)
        let existing = ProfileRecord(
            startPoint: "months", school: "hanafi", welcomeCompletedAt: earlier, locationMode: "none",
            createdAt: earlier
        )
        let record = TourModel.finished(existing, at: Self.date)
        #expect(record.tourCompletedAt == Self.date)
        #expect(record.welcomeCompletedAt == earlier)
        #expect(record.school == "hanafi")
    }
}

@Suite("TourContent")
struct TourContentTests {
    @Test func everyStringResolvesFromTheCatalog() throws {
        let content = TourContent(copy: try CatalogFixture.copy())
        let pairs: [(String, String)] = [
            (content.skip, "tour.skip"), (content.start, "tour.start"), (content.next, "tour.next"),
            (content.back, "tour.back"), (content.finish, "tour.finish"),
        ]
        for (value, key) in pairs {
            #expect(value == CatalogFixture.value(of: key), "\(key)")
        }
    }

    @Test func theHeaderIsTheTitleThenThePosition() throws {
        let content = TourContent(copy: try CatalogFixture.copy())
        let title = try #require(CatalogFixture.value(of: "tour.title"))
        let position = try #require(CatalogFixture.value(of: "tour.position"))
            .replacingOccurrences(of: "{n}", with: "3").replacingOccurrences(of: "{count}", with: "8")
        #expect(content.header(position: 3, count: 8) == "\(title) · \(position)")
    }

    @Test func nextSaysStartOnTheFirstStopAndGoToTodayOnTheLast() throws {
        let content = TourContent(copy: try CatalogFixture.copy())
        #expect(content.nextTitle(position: 1, count: 8) == content.start)
        #expect(content.nextTitle(position: 4, count: 8) == content.next)
        #expect(content.nextTitle(position: 8, count: 8) == content.finish)
    }
}
