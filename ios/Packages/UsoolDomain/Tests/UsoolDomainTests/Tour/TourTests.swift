import Foundation
import Testing
@testable import UsoolDomain

private typealias Item = TourContentFixture.Item

private func profile(_ start: PathProgress.StartPoint?, in profiles: [Item]) -> Item? {
    Tour.profile(for: start, in: profiles) { $0["id"] ?? "" }
}

/// The lesson count is derived from the Path (49), never the prototype's 52.
private let lessonCount = PathStagesFixture.pathOrder.count

@Suite("Tour")
struct TourTests {
    @Test("PG-5: each start point gets the prototype's intro, continue card and three start lessons", arguments: [
        (PathProgress.StartPoint.new, ["3.3", "3.5", "5.7"]),
        (.months, ["2.2", "3.1", "3.6"]),
        (.refresh, ["1.3", "1.4", "2.1"]),
    ])
    func profiles(_ start: PathProgress.StartPoint, _ startLessons: [String]) throws {
        let tour = try TourContentFixture.load()
        let prototype = try PathStagesFixture.contentText("prototype/TourBody.dc.html")
        let chosen = try #require(profile(start, in: tour.profiles))
        #expect(chosen["id"] == start.rawValue)

        // Intro and continue card: present and word for word the prototype's PROFILES entry.
        for field in ["introKicker", "introTag", "introBody", "contKicker", "contTitle", "startLabel", "finishBody"] {
            let value = try #require(chosen[field])
            #expect(!value.isEmpty)
            #expect(prototype.contains(value), "\(field) is not the prototype's text")
        }
        #expect(prototype.contains("contPct: \(try #require(chosen["contPct"]))"))

        // Three start lessons, as lesson ids, with the prototype's titles.
        #expect(chosen.list.count == 3)
        #expect(chosen.list.compactMap { $0["route"] }.compactMap(Tour.lessonId(fromRoute:)) == startLessons)
        for start in chosen.list {
            #expect(prototype.contains(try #require(start["title"])))
        }
    }

    @Test("PG-5: the tour's stops resolve with the chosen profile and the derived lesson count")
    func resolvedStops() throws {
        let tour = try TourContentFixture.load()
        #expect(tour.profiles.count == 3)
        #expect(tour.stops.count == 8)
        #expect(lessonCount == 49)
        for start in PathProgress.StartPoint.allCases {
            let chosen = try #require(profile(start, in: tour.profiles))
            let resolve = { (text: String) in Tour.resolve(text, lessonCount: lessonCount) { chosen[$0] } }
            let stops = Dictionary(uniqueKeysWithValues: tour.stops.map { ($0["key"] ?? "", $0) })

            #expect(resolve(try #require(stops["intro"]?["kicker"])) == chosen["introKicker"])
            #expect(resolve(try #require(stops["intro"]?["body"])) == chosen["introBody"])
            #expect(resolve(try #require(stops["finish"]?["body"])) == chosen["finishBody"])
            #expect(resolve(try #require(stops["path"]?.list.first?["text"])) == chosen["pathTip"])

            let pathBody = resolve(try #require(stops["path"]?["body"]))
            #expect(pathBody.contains("49 lessons"))
            #expect(!pathBody.contains("52"))

            for stop in tour.stops {
                let texts = ["kicker", "title", "body"].compactMap { stop[$0] } + stop.list.compactMap { $0["text"] }
                for text in texts {
                    #expect(!resolve(text).contains("{"), "unresolved placeholder in \(text)")
                }
            }
        }
    }

    @Test("The new profile's first three lessons open the Essentials order")
    func newProfileMatchesEssentialsOrder() throws {
        let tour = try TourContentFixture.load()
        let starts = try #require(profile(.new, in: tour.profiles)).list.compactMap { $0["route"] }
        #expect(starts.compactMap(Tour.lessonId(fromRoute:)) == Array(PathProgress.essentialsOrder.prefix(3)))
    }

    @Test("No start point, or a missing profile, falls back to new (as the prototype does)")
    func fallback() throws {
        let tour = try TourContentFixture.load()
        #expect(profile(nil, in: tour.profiles)?["id"] == "new")
        let withoutMonths = tour.profiles.filter { $0["id"] != "months" }
        #expect(profile(.months, in: withoutMonths)?["id"] == "new")
        #expect(profile(.refresh, in: []) == nil)
    }

    @Test("Routes give lesson ids only for lesson routes", arguments: [
        ("lesson:3.3", "3.3"), ("lesson:3.10", "3.10"), ("lesson:", nil), ("qiblah", nil), ("", nil),
        ("Lesson:3.3", nil), ("lesson:3.3:x", nil),
    ] as [(String, String?)])
    func routes(_ route: String, _ expected: String?) {
        #expect(Tour.lessonId(fromRoute: route) == expected)
    }

    @Test("Resolve fills known placeholders and leaves unknown ones visible")
    func resolveEdges() {
        let fields = ["a": "Alpha", "empty": ""]
        let resolve = { (text: String) in Tour.resolve(text, lessonCount: 49) { fields[$0] } }
        #expect(resolve("{lessonCount} lessons") == "49 lessons")
        #expect(resolve("{profile.a} and {profile.a}") == "Alpha and Alpha")
        #expect(resolve("[{profile.empty}]") == "[]")
        #expect(resolve("{profile.missing}") == "{profile.missing}")
        #expect(resolve("{other} {lessonCount}") == "{other} 49")
        #expect(resolve("no placeholders") == "no placeholders")
        #expect(resolve("open { only") == "open { only")
        #expect(resolve("} {") == "} {")
        #expect(resolve("{}") == "{}")
        #expect(resolve("") == "")
    }
}
