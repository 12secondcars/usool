import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G2-24 SP-4 AnalyticsEvent matches 10 Onboarding §6 exactly")
@MainActor
struct AnalyticsEventSchemaTests {
    /// The table in docs/10 §6, as ADR 026 §6 reads it, with `school` left out (H-41 (6) default) and
    /// `app_version` added by the client on `app_opened` only. One row per case, in `AnalyticsSamples.all` order.
    static let expected: [(name: String, keys: Set<String>)] = [
        ("app_opened", ["is_first_open", "app_version"]),
        ("opening_shown", ["duration_ms"]),
        ("welcome_step_completed", ["step", "start_point", "intention_written"]),
        ("tour_step_viewed", ["step", "profile"]),
        ("tour_skipped", ["at_step"]),
        ("tour_completed", ["at_step"]),
        ("permission_prompted", ["type"]),
        ("permission_result", ["type", "granted"]),
        ("lesson_opened", ["lesson_id", "is_essential", "source"]),
        ("lesson_completed", ["lesson_id", "is_essential", "source"]),
        ("checkin_completed", ["lesson_id", "score", "attempt"]),
        ("guide_step_reached", ["guide", "step"]),
        ("guide_completed", ["guide"]),
        ("pray_now_bridge_shown", ["prayer"]),
        ("pray_now_accepted", ["prayer"]),
        ("prayer_marked", ["prayer", "minutes_after_start"]),
        ("qiblah_aligned", ["source"]),
        ("dhikr_completed", ["kind"]),
        ("heart_state_selected", ["state"]),
        ("circle_handoff", ["target_type"]),
    ]

    static let fixedKeys: Set<String> = ["$process_person_profile", "$geoip_disable"]

    @Test("There are 20 events, as ADR 026 counts, and the samples cover every case once")
    func twentyEvents() {
        #expect(AnalyticsSamples.all.count == 20)
        #expect(Set(AnalyticsSamples.all.map(AnalyticsSamples.marker(of:))).count == 20)
        #expect(Self.expected.count == 20)
    }

    @Test("SP-4: every case has its wire name and exactly its property keys, plus the two fixed properties")
    func everyCaseNameAndKeys() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for event in AnalyticsSamples.all { rig.client.track(event) }
        await rig.client.flush()
        let sent = try await rig.sentEvents()
        #expect(sent.count == 20)
        for (event, (name, keys)) in zip(sent, Self.expected) {
            #expect(event.name == name)
            #expect(Set(event.properties.keys) == keys.union(Self.fixedKeys), "\(name)")
            #expect(event.topLevelKeys == ["event", "distinct_id", "properties", "timestamp"], "\(name)")
        }
    }

    @Test("SP-4: the fixed properties are always false and true, never identify, and no IP is sent")
    func fixedProperties() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for event in AnalyticsSamples.all { rig.client.track(event) }
        await rig.client.flush()
        for event in try await rig.sentEvents() {
            #expect(event.properties["$process_person_profile"] as? Bool == false)
            #expect(event.properties["$geoip_disable"] as? Bool == true)
            #expect(event.properties["$ip"] == nil)
            #expect(event.properties["$set"] == nil)
            #expect(event.properties["distinct_id"] == nil, "the id sits at the top level of the event only")
        }
        let names = try await rig.sentEvents().map(\.name)
        #expect(!names.contains { $0.hasPrefix("$") }, "no $identify, $create_alias, $groupidentify or $set events")
    }

    @Test("SP-4: school is not sent on welcome_step_completed (H-41 (6), H-26 default)")
    func noSchool() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        rig.client.track(.welcomeStepCompleted(step: .three, startPoint: .refresh, intentionWritten: true))
        await rig.client.flush()
        let event = try #require(try await rig.sentEvents().first)
        #expect(event.properties["school"] == nil)
        #expect(event.properties["intention_written"] as? Bool == true)
        #expect(event.properties["step"] as? Int == 3)
        #expect(event.properties["start_point"] as? String == "refresh")
    }

    @Test("SP-4: app_version appears on app_opened only, and comes from the client, not the caller")
    func appVersionOnlyOnAppOpened() async throws {
        let rig = AnalyticsRig(appVersion: "1.2.3")
        rig.client.setConsent(.optedIn)
        for event in AnalyticsSamples.all { rig.client.track(event) }
        await rig.client.flush()
        for event in try await rig.sentEvents() {
            if event.name == "app_opened" {
                #expect(event.properties["app_version"] as? String == "1.2.3")
                #expect(event.properties["is_first_open"] as? Bool == true)
            } else {
                #expect(event.properties["app_version"] == nil, "\(event.name)")
            }
        }
    }

    @Test("A bundle version that is not a plain version string is replaced, so it cannot carry text")
    func appVersionIsSanitised() async throws {
        let rig = AnalyticsRig(appVersion: "my notes: I feel guilty")
        rig.client.setConsent(.optedIn)
        rig.client.track(.appOpened(isFirstOpen: false))
        await rig.client.flush()
        let event = try #require(try await rig.sentEvents().first)
        #expect(event.properties["app_version"] as? String == "unknown")
    }

    @Test("Property values are the documented ones: ids, enum words and numbers")
    func values() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for event in AnalyticsSamples.all { rig.client.track(event) }
        await rig.client.flush()
        let byName = Dictionary(uniqueKeysWithValues: try await rig.sentEvents().map { ($0.name, $0.properties) })
        #expect(byName["opening_shown"]?["duration_ms"] as? Int == 1_800)
        #expect(byName["lesson_opened"]?["lesson_id"] as? String == "1.3")
        #expect(byName["lesson_opened"]?["source"] as? String == "today")
        #expect(byName["permission_prompted"]?["type"] as? String == "location")
        #expect(byName["permission_result"]?["granted"] as? Bool == true)
        #expect(byName["checkin_completed"]?["score"] as? Int == 3)
        #expect(byName["checkin_completed"]?["attempt"] as? Int == 1)
        #expect(byName["guide_step_reached"]?["guide"] as? String == "wudu")
        #expect(byName["prayer_marked"]?["minutes_after_start"] as? String == "15-29")
        #expect(byName["prayer_marked"]?["prayer"] as? String == "maghrib")
        #expect(byName["circle_handoff"]?["target_type"] as? String == "masjid")
        #expect(byName["heart_state_selected"]?["state"] as? String == "ease")
        #expect(byName["tour_step_viewed"]?["profile"] as? String == "new")
    }

    @Test("Wire values for the closed enums are the ones in the table")
    func enumWireValues() {
        #expect(AnalyticsEvent.PermissionKind.allCases.map(\.rawValue) == ["location", "notifications", "face_id"])
        #expect(AnalyticsEvent.StartPoint.allCases.map(\.rawValue) == ["new", "months", "refresh"])
        #expect(AnalyticsEvent.LessonSource.allCases.map(\.rawValue) == ["today", "path", "tour", "link"])
        #expect(AnalyticsEvent.Prayer.allCases.map(\.rawValue) == ["fajr", "zuhr", "asr", "maghrib", "isha"])
        #expect(AnalyticsEvent.Guide.allCases.map(\.rawValue) == ["wudu", "prayer"])
        #expect(AnalyticsEvent.QiblahSource.allCases.map(\.rawValue) == ["sensor", "manual"])
        #expect(AnalyticsEvent.DhikrKind.allCases.map(\.rawValue) == ["salawat"])
        #expect(AnalyticsEvent.HeartState.allCases.map(\.rawValue) == ["obey", "slip", "ease", "hardship"])
        #expect(AnalyticsEvent.CircleTarget.allCases.map(\.rawValue) == ["masjid", "circle"])
        #expect(AnalyticsEvent.WelcomeStep.allCases.map(\.rawValue) == [1, 2, 3])
    }

    @Test("The minutes_after_start buckets are the ADR's proposed ones (H-41 (5) is open)")
    func proposedBuckets() {
        let buckets = AnalyticsEvent.MinutesAfterStart.allCases.map(\.rawValue)
        #expect(buckets == ["0-14", "15-29", "30-59", "60-119", "120+"])
        let cases: [(Int, AnalyticsEvent.MinutesAfterStart)] = [
            (-5, .under15), (0, .under15), (14, .under15), (15, .under30), (29, .under30), (30, .under60),
            (59, .under60), (60, .under120), (119, .under120), (120, .later), (900, .later),
        ]
        for (minutes, bucket) in cases {
            #expect(AnalyticsEvent.MinutesAfterStart(minutes: minutes) == bucket, "\(minutes)")
        }
    }

    @Test("A lesson id has the pack's shape and nothing else")
    func lessonRef() {
        for good in ["1.1", "7.7", "3.12", "12.4", "49.0"] { #expect(AnalyticsEvent.LessonRef(good)?.id == good) }
        let bad = [
            "", "1", "1.", ".1", "123.1", "1.123", "a.1", "1.b", "1.3 ", " 1.3", "1.3\n", "1,3", "1.3.4",
            "I felt low today", "٣.١", "1.3\u{0}",
        ]
        for bad in bad {
            #expect(AnalyticsEvent.LessonRef(bad) == nil, "\(bad.debugDescription)")
        }
    }

    @Test("An integer outside its documented range drops the event instead of sending it")
    func outOfRangeIsDropped() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        let bad: [AnalyticsEvent] = [
            .tourStepViewed(step: 0, profile: .new), .tourStepViewed(step: 9, profile: .new),
            .tourSkipped(atStep: 0), .tourCompleted(atStep: 9),
            .guideStepReached(.wudu, step: 10), .guideStepReached(.prayer, step: 13), .guideStepReached(.wudu, step: 0),
            .openingShown(durationMilliseconds: -1), .openingShown(durationMilliseconds: 3_600_001),
            .checkinCompleted(AnalyticsSamples.lesson, score: -1, attempt: 1),
            .checkinCompleted(AnalyticsSamples.lesson, score: 1, attempt: 0),
        ]
        for event in bad { rig.client.track(event) }
        #expect(rig.client.queuedEventCount == 0)
        rig.client.track(.guideStepReached(.wudu, step: 9))
        rig.client.track(.guideStepReached(.prayer, step: 12))
        #expect(rig.client.queuedEventCount == 2)
    }

    @Test("No analytics event can carry text: every associated value is a Bool, an Int, a closed enum or a LessonRef")
    func noFreeTextAnywhere() {
        for event in AnalyticsSamples.all {
            for value in Self.leaves(of: event) {
                #expect(!(value is String), "\(event) carries a String")
                let allowed = value is Bool || value is Int || value is AnalyticsEvent.LessonRef
                    || Mirror(reflecting: value).displayStyle == .enum
                #expect(allowed, "\(event) carries \(type(of: value))")
            }
        }
    }

    /// The associated values of one case (a case with several values is a tuple, a case with one is the value).
    static func leaves(of event: AnalyticsEvent) -> [Any] {
        guard let payload = Mirror(reflecting: event).children.first?.value else { return [] }
        let tuple = Mirror(reflecting: payload)
        return tuple.displayStyle == .tuple ? tuple.children.map(\.value) : [payload]
    }
}
