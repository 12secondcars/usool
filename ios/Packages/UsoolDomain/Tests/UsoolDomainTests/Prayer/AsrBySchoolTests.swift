import Foundation
import Testing
@testable import UsoolDomain

@Suite("ʿAsr by school and prayer descriptions")
struct AsrBySchoolTests {
    let schedule = Toronto.twoDaySchedule()

    @Test("PR-2 Toronto 2026-11-29 13:00, Hanafi: next is ʿAsr at 3:01 PM; the description carries 2:24 PM")
    func hanafiSeesHanafiAsr() throws {
        let next = try #require(schedule.next(after: Toronto.at(13, 0), school: .hanafi))
        #expect(next.name == .asr)
        #expect(clockText(next.time) == "3:01 PM")
        guard case .asrHanafi(let standardAsr) = next.description else {
            Issue.record("expected the Hanafi ʿAsr description, got \(next.description)")
            return
        }
        #expect(clockText(standardAsr) == "2:24 PM")
        #expect(next.description.catalogKey == "today.prayerDesc.asrHanafi")
    }

    struct SchoolCase: Sendable, CustomTestStringConvertible {
        let school: SchoolOfLaw
        let mainAsr: String
        let otherAsr: String
        let key: String
        var testDescription: String { "\(school) → \(mainAsr), description \(otherAsr)" }
    }

    static let schoolCases: [SchoolCase] = [
        SchoolCase(school: .hanafi, mainAsr: "3:01 PM", otherAsr: "2:24 PM", key: "today.prayerDesc.asrHanafi"),
        SchoolCase(school: .maliki, mainAsr: "2:24 PM", otherAsr: "3:01 PM", key: "today.prayerDesc.asr"),
        SchoolCase(school: .shafii, mainAsr: "2:24 PM", otherAsr: "3:01 PM", key: "today.prayerDesc.asr"),
        SchoolCase(school: .hanbali, mainAsr: "2:24 PM", otherAsr: "3:01 PM", key: "today.prayerDesc.asr"),
        SchoolCase(school: .unsure, mainAsr: "2:24 PM", otherAsr: "3:01 PM", key: "today.prayerDesc.asr"),
    ]

    @Test("Hanafi users see Hanafi ʿAsr; everyone else sees the standard time with the Hanafi time described",
          arguments: schoolCases)
    func mainAsrForEachSchool(_ testCase: SchoolCase) throws {
        let day = try #require(schedule.day(for: Toronto.snapshotDay))
        #expect(clockText(day.mainAsr(for: testCase.school)) == testCase.mainAsr)

        let asr = try #require(day.prayers(for: testCase.school).first { $0.name == .asr })
        #expect(clockText(asr.time) == testCase.mainAsr)
        #expect(asr.description.catalogKey == testCase.key)
        switch asr.description {
        case .asr(let hanafiAsr), .asrHanafi(let hanafiAsr):
            #expect(clockText(hanafiAsr) == testCase.otherAsr)
        default:
            Issue.record("ʿAsr has a non-ʿAsr description: \(asr.description)")
        }
    }

    @Test("Only the Hanafi school uses the Hanafi ʿAsr method", arguments: SchoolOfLaw.allCases)
    func asrMethodPerSchool(school: SchoolOfLaw) {
        #expect(school.asrMethod == (school == .hanafi ? .hanafi : .standard))
    }

    @Test("A day lists the five prayers in order with their description inputs")
    func fivePrayersInOrder() throws {
        let day = try #require(schedule.day(for: Toronto.snapshotDay))
        let prayers = day.prayers(for: .maliki)
        #expect(prayers.map(\.name) == [.fajr, .zuhr, .asr, .maghrib, .isha])
        #expect(prayers.map { clockText($0.time) } == ["6:04 AM", "12:06 PM", "2:24 PM", "4:43 PM", "6:08 PM"])
        #expect(prayers.allSatisfy { $0.date == Toronto.snapshotDay && $0.source == .api })
        #expect(prayers.map(\.description.catalogKey) == [
            "today.prayerDesc.fajr", "today.prayerDesc.zuhr", "today.prayerDesc.asr",
            "today.prayerDesc.maghrib", "today.prayerDesc.isha",
        ])
        guard case .fajr(let sunrise) = prayers[0].description else {
            Issue.record("Fajr's description should carry sunrise")
            return
        }
        #expect(clockText(sunrise) == "7:29 AM")
    }

    @Test("Prayer names keep the raw values stored by PrayerLogEntry and NotificationSchedule")
    func rawValuesMatchStorage() {
        #expect(PrayerName.allCases.map(\.rawValue) == ["fajr", "zuhr", "asr", "maghrib", "isha"])
        #expect(SchoolOfLaw.allCases.map(\.rawValue) == ["hanafi", "maliki", "shafii", "hanbali", "unsure"])
    }
}
