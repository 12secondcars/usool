import Foundation
import Testing
import UsoolData
import UsoolDomain
@testable import UsoolFeatures

// G3-03: Welcome, one step per screen (PRD §6.1).

@MainActor
@Suite("WelcomeModel")
struct WelcomeModelTests {
    private static let date = Date(timeIntervalSince1970: 1_796_000_000)

    @Test func itStartsOnStepOneWithTheDefaults() {
        let model = WelcomeModel()
        #expect(model.step == 1)
        #expect(model.startPoint == .new)
        #expect(model.school == .unsure)
        #expect(model.intention.isEmpty)
        #expect(!model.showsBack)
        #expect(!model.isLastStep)
    }

    @Test func nextAndBackMoveOneStepAndStopAtTheEnds() {
        let model = WelcomeModel()
        model.back()
        #expect(model.step == 1)
        model.next()
        #expect(model.step == 2)
        #expect(model.showsBack)
        model.next()
        #expect(model.step == 3)
        #expect(model.isLastStep)
        model.next()
        #expect(model.step == WelcomeModel.stepCount)
        model.back()
        #expect(model.step == 2)
    }

    @Test func backKeepsEveryAnswer() {
        let model = WelcomeModel()
        model.startPoint = .refresh
        model.next()
        model.school = .hanafi
        model.next()
        model.intention = "to pray"
        model.back()
        model.back()
        #expect(model.startPoint == .refresh)
        #expect(model.school == .hanafi)
        #expect(model.intention == "to pray")
    }

    @Test func theIntentionIsCutAtFiveHundredCharacters() {
        let model = WelcomeModel()
        model.intention = String(repeating: "a", count: 600)
        #expect(model.intention.count == WelcomeModel.intentionLimit)
        #expect(WelcomeModel.intentionLimit == 500)
    }

    @Test func finishingWritesTheAnswersAndTheCompletionDateOnAFirstLaunch() {
        let model = WelcomeModel()
        model.startPoint = .months
        model.school = .shafii
        model.intention = "  to grow closer to God  "
        let record = model.profile(updating: nil, at: Self.date)
        #expect(record.startPoint == "months")
        #expect(record.school == "shafii")
        #expect(record.intention == "to grow closer to God")
        #expect(record.welcomeCompletedAt == Self.date)
        #expect(record.tourCompletedAt == nil)
        #expect(record.createdAt == Self.date)
        #expect(record.locationMode == "none")
    }

    @Test func anEmptyIntentionIsNotStored() {
        let model = WelcomeModel()
        model.intention = "   "
        #expect(model.profile(updating: nil, at: Self.date).intention == nil)
    }

    @Test func afterAResetFinishingKeepsTheRestOfTheProfile() {
        let earlier = Date(timeIntervalSince1970: 1_700_000_000)
        let existing = ProfileRecord(
            school: "maliki", locationMode: "manual", placeName: "Toronto", calcMethod: 3, createdAt: earlier
        )
        let model = WelcomeModel(profile: existing)
        #expect(model.school == .maliki)
        let record = model.profile(updating: existing, at: Self.date)
        #expect(record.createdAt == earlier)
        #expect(record.locationMode == "manual")
        #expect(record.placeName == "Toronto")
        #expect(record.calcMethod == 3)
        #expect(record.welcomeCompletedAt == Self.date)
    }

    @Test func aFinishedWelcomeIsNotAFirstLaunchAnyMore() async throws {
        let container = try UsoolModelContainer.inMemory()
        let profiles = ProfileRepository(container: container)
        try await profiles.save(WelcomeModel().profile(updating: nil, at: Self.date))
        let session = AppSession(
            content: try PackFixture.store(), container: container, profiles: profiles,
            profile: await profiles.profile(),
            settings: SettingsRepository(defaults: UserDefaults(suiteName: "usool.test.\(UUID().uuidString)")!)
        )
        #expect(!session.isFirstLaunch)
    }
}

@Suite("WelcomeContent")
struct WelcomeContentTests {
    @Test func everyStringResolvesFromTheCatalog() throws {
        let content = WelcomeContent(copy: try CatalogFixture.copy())
        let pairs: [(String, String)] = [
            (content.bismillah, "opening.bismillah"), (content.bismillahMeaning, "welcome.bismillahMeaning"),
            (content.title, "welcome.title"), (content.body, "welcome.body"),
            (content.startQuestion, "welcome.startQuestion"), (content.schoolQuestion, "welcome.schoolQuestion"),
            (content.whatsThis, "welcome.whatsThis"), (content.intention, "welcome.intention"),
            (content.intentionPlaceholder, "welcome.intentionPlaceholder"),
            (content.intentionPrivacy, "welcome.intentionPrivacy"), (content.cta, "welcome.cta"),
            (content.next, "welcome.next"), (content.back, "welcome.back"),
        ]
        for (value, key) in pairs {
            #expect(value == CatalogFixture.value(of: key), "\(key)")
        }
    }

    @Test func theStepLabelFillsInTheNumber() throws {
        let content = WelcomeContent(copy: try CatalogFixture.copy())
        let template = try #require(CatalogFixture.value(of: "welcome.stepLabel"))
        #expect(content.stepLabel(2) == template.replacingOccurrences(of: "{n}", with: "2"))
    }

    @Test func theStartingPointsAreTheThreeOfThePathInOrder() throws {
        let content = WelcomeContent(copy: try CatalogFixture.copy())
        #expect(content.startOptions.map(\.id) == PathProgress.StartPoint.allCases)
        for option in content.startOptions {
            let key = "welcome.startQuestion.\(option.id.rawValue)"
            #expect(option.label == CatalogFixture.value(of: "\(key).label"))
            #expect(option.sub == CatalogFixture.value(of: "\(key).sub"))
        }
    }

    @Test func theSchoolsAreTheFiveChipsInOrder() throws {
        let content = WelcomeContent(copy: try CatalogFixture.copy())
        #expect(content.schools.map(\.id) == SchoolOfLaw.allCases)
        for school in content.schools {
            #expect(school.label == CatalogFixture.value(of: "welcome.school.\(school.id.rawValue)"))
        }
    }

    @Test func eachSchoolHasItsNote() throws {
        let content = WelcomeContent(copy: try CatalogFixture.copy())
        #expect(content.schoolNote(for: .unsure) == CatalogFixture.value(of: "welcome.schoolNote.unsure"))
        #expect(content.schoolNote(for: .maliki) == CatalogFixture.value(of: "welcome.schoolNote.maliki"))
        let other = try #require(CatalogFixture.value(of: "welcome.schoolNote.other"))
        for school in [SchoolOfLaw.hanafi, .shafii, .hanbali] {
            let name = try #require(CatalogFixture.value(of: "welcome.school.\(school.rawValue)"))
            #expect(content.schoolNote(for: school) == other.replacingOccurrences(of: "{School}", with: name))
        }
    }

    @Test func theStepCountIsTheOneInTheStepLabel() throws {
        let template = try #require(CatalogFixture.value(of: "welcome.stepLabel"))
        #expect(template.hasSuffix("of \(WelcomeModel.stepCount)"))
    }
}
