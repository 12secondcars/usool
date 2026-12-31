import Foundation
import Testing
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolPlatform
import UsoolUI
@testable import UsoolFeatures

// G3-07: the lesson screen (PRD §6.5). Progress is saved when the lesson opens and as blocks scroll past, the
// lesson is completed on the final button, the reader's school and Show Arabic reach the renderer, and the private
// note stays behind the notes lock.

@MainActor
@Suite("LessonModel")
struct LessonModelTests {
    private nonisolated static let date = Date(timeIntervalSince1970: 1_796_000_000)

    @MainActor
    private struct Fixture {
        let store: ContentStore
        let stores: LessonStores
        let unlock: NotesUnlock

        init() throws {
            unlock = NotesUnlock()
            store = try PackFixture.store()
            let container = try UsoolModelContainer.inMemory()
            stores = LessonStores(
                progress: LessonProgressRepository(container: container),
                notes: ReflectionRepository(container: container)
            )
        }

        func model(
            _ id: String, school: SchoolOfLaw = .unsure, showArabic: Bool = true, notesLocked: Bool = false
        ) throws -> LessonModel {
            let preferences = LessonPreferences(showArabic: showArabic, school: school, notesLockEnabled: notesLocked)
            return try #require(
                LessonModel(lessonId: id, store: store, stores: stores, preferences: preferences, unlock: unlock)
            )
        }
    }

    @Test func aLessonTheStoreDoesNotHaveHasNoModel() throws {
        let fixture = try Fixture()
        let preferences = LessonPreferences(showArabic: true, school: .unsure, notesLockEnabled: false)
        #expect(LessonModel(
            lessonId: "0.0", store: fixture.store, stores: fixture.stores, preferences: preferences,
            unlock: fixture.unlock
        ) == nil)
    }

    @Test func openingALessonMarksItInProgressWithItsContentVersion() async throws {
        let fixture = try Fixture()
        let model = try fixture.model("1.1")
        await model.open(at: Self.date)
        let record = try #require(await fixture.stores.progress.progress(for: "1.1"))
        #expect(record.status == .inProgress)
        #expect(record.startedAt == Self.date)
        #expect(record.contentVersion == model.lesson.contentVersion)
    }

    @Test func theFurthestBlockReachedIsSavedAndScrollingBackDoesNotMoveIt() async throws {
        let fixture = try Fixture()
        let model = try fixture.model("1.1")
        let ids = model.lesson.blocks.map(\.id)
        try #require(ids.count > 2)
        await model.open(at: Self.date)
        await model.reached(ids[2])
        await model.reached(ids[1])
        await model.reached("not-a-block")
        #expect(await fixture.stores.progress.progress(for: "1.1")?.lastBlockId == ids[2])
    }

    @Test func theFinalButtonCompletesTheLessonAndOpensItsCheckIn() async throws {
        let fixture = try Fixture()
        let model = try fixture.model("1.3")
        await model.open(at: Self.date)
        #expect(await model.finish(at: Self.date) == .push(.checkIn(lessonId: "1.3")))
        #expect(await fixture.stores.progress.progress(for: "1.3")?.status == .completed)
    }

    @Test func withoutACheckInTheFinalButtonOpensTheNextLessonInPlace() async throws {
        let fixture = try Fixture()
        let model = try fixture.model("1.1")
        #expect(await model.finish(at: Self.date) == .replace(.lesson(id: "1.2")))
        #expect(await fixture.stores.progress.progress(for: "1.1")?.completedAt == Self.date)
    }

    @Test func theLastLessonOfAStageGoesBackToThePath() async throws {
        let fixture = try Fixture()
        let model = try fixture.model("1.4")
        #expect(model.context.destination == .endOfPath)
        #expect(await model.finish(at: Self.date) == .back)
    }

    @Test func previousOpensTheLessonBeforeInPlace() throws {
        let fixture = try Fixture()
        #expect(try fixture.model("1.2").previousExit == .replace(.lesson(id: "1.1")))
        #expect(try fixture.model("1.1").previousExit == nil)
    }

    @Test func theReadersSchoolAndShowArabicReachTheRenderer() throws {
        let fixture = try Fixture()
        let maliki = try fixture.model("3.4", school: .maliki, showArabic: false)
        #expect(maliki.settings == LessonRenderSettings(showArabic: false, userSchool: .maliki))
        #expect(try fixture.model("3.4", school: .hanafi).settings.userSchool == .hanafi)
        #expect(try fixture.model("3.4", school: .shafii).settings.userSchool == .shafii)
        #expect(try fixture.model("3.4", school: .hanbali).settings.userSchool == .hanbali)
        #expect(try fixture.model("3.4").settings.userSchool == nil, "unsure highlights nothing")
    }

    @Test func linksOpenTheirScreensOrTabs() throws {
        let model = try Fixture().model("1.1")
        #expect(model.exit(for: .lesson("3.5")) == .push(.lesson(id: "3.5")))
        #expect(model.exit(for: .checkIn("1.3")) == .push(.checkIn(lessonId: "1.3")))
        #expect(model.exit(for: .schoolsCompare(2)) == .push(.schoolsCompare(part: 2)))
        #expect(model.exit(for: .names) == .push(.names))
        #expect(model.exit(for: .circle) == .push(.circle))
        #expect(model.exit(for: .prayer) == .tab(.prayer))
        #expect(model.exit(for: .heart) == .tab(.heart))
        #expect(model.exit(for: .unknown("suhur")) == nil)
    }

    @Test func aWordChipOpensItsWordInItsSet() throws {
        let fixture = try Fixture()
        let model = try fixture.model("1.3")
        let word = try #require(fixture.store.word(id: "ihsan"))
        #expect(model.exit(forWord: "ihsan") == .push(.word(setId: word.set.rawValue, wordId: "ihsan")))
        #expect(model.exit(forWord: "not-a-word") == nil)
    }

    @Test func theNoteIsReadWhenTheLessonOpensAndSavedOrClearedOnLeaving() async throws {
        let fixture = try Fixture()
        try await fixture.stores.notes.save(lessonId: "1.3", text: "Before", at: Self.date)
        let model = try fixture.model("1.3")
        await model.open(at: Self.date)
        #expect(model.noteLock == .hidden)
        #expect(model.note == "Before")
        model.note = "After"
        await model.saveNote(at: Self.date)
        #expect(await fixture.stores.notes.note(for: "1.3")?.text == "After")
        model.note = "  \n"
        await model.saveNote(at: Self.date)
        #expect(await fixture.stores.notes.note(for: "1.3") == nil)
    }

    @Test func withTheLockOnTheNoteIsNotReadUntilTheOwnerUnlocks() async throws {
        let fixture = try Fixture()
        try await fixture.stores.notes.save(lessonId: "1.3", text: "Private", at: Self.date)
        let model = try fixture.model("1.3", notesLocked: true)
        await model.open(at: Self.date)
        #expect(model.noteLock == .locked)
        #expect(model.note.isEmpty)
        model.note = "typed while locked"
        await model.saveNote(at: Self.date)
        #expect(await fixture.stores.notes.note(for: "1.3")?.text == "Private", "a locked note is never written")

        let refused = ScriptedBiometrics(results: [.cancelled])
        await model.unlock(with: refused, reason: "Unlock your private notes.")
        #expect(model.noteLock == .locked)
        #expect(!fixture.unlock.isUnlocked)

        let owner = ScriptedBiometrics(results: [.authenticated])
        await model.unlock(with: owner, reason: "Unlock your private notes.")
        #expect(model.noteLock == .unlocked)
        #expect(model.note == "Private")
        #expect(owner.reasons == ["Unlock your private notes."])
        #expect(fixture.unlock.isUnlocked)
    }

    @Test func anUnlockLastsUntilTheAppLocksAgain() async throws {
        let fixture = try Fixture()
        fixture.unlock.unlocked()
        let model = try fixture.model("1.3", notesLocked: true)
        #expect(model.noteLock == .unlocked)
        fixture.unlock.lock()
        #expect(model.noteLock == .locked)
        #expect(model.note.isEmpty, "locking again drops the note from the screen")
    }
}
