import Foundation
import Observation
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// Where a lesson writes: its progress, its private note, and content reports (with the app version they carry).
struct LessonStores {
    let progress: LessonProgressRepository
    let notes: ReflectionRepository
    let reports: any ContentReportSender
    let appVersion: String
}

/// Where "Report an issue" stands.
enum LessonReportState: Equatable {
    case idle, sending, failed
    /// Sent: the sheet closes and the lesson thanks the reader.
    case sent
}

/// The reader's settings a lesson reads when it opens (PRD §6.5): Show Arabic, their school, and whether the private
/// notes are locked.
struct LessonPreferences: Equatable {
    var showArabic: Bool
    var school: SchoolOfLaw
    var notesLockEnabled: Bool
}

/// Where a lesson sends the reader.
enum LessonExit: Equatable {
    /// On top of the lesson, so back returns to it (a check-in, a linked screen).
    case push(AppRoute)
    /// In the lesson's place, so back still returns to where the lesson was opened from (the next or previous
    /// lesson).
    case replace(AppRoute)
    case tab(UsoolTab)
    /// Back to where the lesson was opened from (the last lesson of a stage).
    case back
    /// Large steps finished (G3-10, PRD 6.8): back to Today, offering to mark the prayer whose time is in progress.
    case today(offerMark: PrayerName?)
}

/// Whether the private notes are open, for the whole app: one unlock opens every note until the app goes to the
/// background (PRD §6.5, "unlocking lasts until the app goes to the background").
@MainActor
@Observable
final class NotesUnlock {
    private(set) var isUnlocked = false

    func unlocked() { isUnlocked = true }

    func lock() { isUnlocked = false }
}

/// One lesson on screen (G3-07, PRD §6.5): the lesson and its place from the pack, the reader's settings, the saved
/// progress and the private note. Rendering is `LessonRenderer`'s; this decides what is saved and where each button
/// goes.
@MainActor
@Observable
final class LessonModel {
    let lesson: Lesson
    let context: LessonContext
    let settings: LessonRenderSettings
    private let store: ContentStore
    private let stores: LessonStores
    private let notesLockEnabled: Bool
    private let unlock: NotesUnlock
    private var isUnlocking = false
    private var furthestBlock: Int?
    private var draft = ""
    /// What the reader has typed into the report sheet; kept if sending fails or the sheet is closed.
    var reportText = ""
    private(set) var reportState = LessonReportState.idle

    init?(
        lessonId: String, store: ContentStore, stores: LessonStores, preferences: LessonPreferences,
        unlock: NotesUnlock
    ) {
        guard let lesson = store.lesson(id: lessonId) else { return nil }
        self.lesson = lesson
        self.store = store
        self.stores = stores
        self.unlock = unlock
        context = LessonContext(store: store, lesson: lesson)
        settings = LessonRenderSettings(showArabic: preferences.showArabic, userSchool: Self.tag(preferences.school))
        notesLockEnabled = preferences.notesLockEnabled
    }

    // MARK: Progress

    /// Marks the lesson in progress (a completed lesson stays completed) and reads the note if it is not locked.
    func open(at date: Date) async {
        try? await stores.progress.start(lessonId: lesson.id, contentVersion: lesson.contentVersion, at: date)
        if noteLock.showsNote { await readNote() }
    }

    /// A block scrolled into view. Only the furthest block reached is saved, so scrolling back up keeps the place.
    func reached(_ blockId: String) async {
        guard let index = lesson.blocks.firstIndex(where: { $0.id == blockId }),
              index > (furthestBlock ?? -1) else { return }
        furthestBlock = index
        try? await stores.progress.setLastBlock(blockId, lessonId: lesson.id)
    }

    /// The final button: the lesson is completed, then the reader goes to its check-in, the next lesson, or back.
    func finish(at date: Date) async -> LessonExit {
        try? await stores.progress.complete(lessonId: lesson.id, contentVersion: lesson.contentVersion, at: date)
        await saveNote(at: date)
        switch context.destination {
        case .checkIn: return .push(.checkIn(lessonId: lesson.id))
        case .next: return lesson.next?.lessonId.map { .replace(.lesson(id: $0)) } ?? .back
        case .endOfPath: return .back
        }
    }

    var previousExit: LessonExit? {
        guard let stage = store.stage(forLesson: lesson), let index = stage.lessonIds.firstIndex(of: lesson.id),
              index > 0 else { return nil }
        return .replace(.lesson(id: stage.lessonIds[index - 1]))
    }

    // MARK: Links

    func exit(for link: LessonLink) -> LessonExit? {
        switch link {
        case let .lesson(id): .push(.lesson(id: id))
        case let .checkIn(id): .push(.checkIn(lessonId: id))
        case let .schoolsCompare(part): .push(.schoolsCompare(part: part))
        case .names: .push(.names)
        case .circle: .push(.circle)
        case .prayer: .tab(.prayer)
        case .path: .tab(.path)
        case .heart: .tab(.heart)
        case .unknown: nil
        }
    }

    func exit(forWord id: String) -> LessonExit? {
        store.word(id: id).map { .push(.word(setId: $0.set.rawValue, wordId: $0.id)) }
    }

    // MARK: Report an issue

    /// The sheet opens (again): a failure line from an earlier try is cleared; the text is kept.
    func openReport() {
        reportState = .idle
    }

    /// Sends the trimmed text with the lesson id, the block the reader had reached (the first block before any
    /// scrolling), the content version and the app version. Nothing else leaves the phone.
    func sendReport() async {
        let message = reportText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty, reportState != .sending,
              let blockId = furthestBlock.map({ lesson.blocks[$0].id }) ?? lesson.blocks.first?.id else { return }
        reportState = .sending
        let report = ContentReport(
            lessonId: lesson.id, blockId: blockId, contentVersion: lesson.contentVersion,
            appVersion: stores.appVersion, message: message
        )
        do {
            try await stores.reports.send(report)
            reportText = ""
            reportState = .sent
        } catch {
            reportState = .failed
        }
    }

    // MARK: The private note

    var noteLock: NotesLockState {
        guard notesLockEnabled else { return .hidden }
        if unlock.isUnlocked { return .unlocked }
        return isUnlocking ? .unlocking : .locked
    }

    /// The note as the screen shows it. While the lock is closed it is empty and edits are dropped, so the text never
    /// reaches a view.
    var note: String {
        get { noteLock.showsNote ? draft : "" }
        set { if noteLock.showsNote { draft = newValue } }
    }

    /// Saves the note, or deletes it when it is only spaces. Nothing is written while the lock is closed.
    func saveNote(at date: Date) async {
        guard noteLock.showsNote else { return }
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty {
            try? await stores.notes.delete(lessonId: lesson.id)
        } else {
            try? await stores.notes.save(lessonId: lesson.id, text: draft, at: date)
        }
    }

    /// Asks the device owner; only `.authenticated` opens the notes, for every lesson, until the app locks again.
    func unlock(with biometrics: any Biometrics, reason: String) async {
        guard noteLock == .locked else { return }
        isUnlocking = true
        let result = await biometrics.authenticate(reason: reason)
        isUnlocking = false
        guard result == .authenticated else { return }
        unlock.unlocked()
        await readNote()
    }

    private func readNote() async {
        draft = await stores.notes.note(for: lesson.id)?.text ?? ""
    }

    private static func tag(_ school: SchoolOfLaw) -> TagSchool? {
        switch school {
        case .hanafi: .hanafi
        case .maliki: .maliki
        case .shafii: .shafii
        case .hanbali: .hanbali
        case .unsure: nil
        }
    }
}

private extension NotesLockState {
    /// The note is on screen only with the lock off or opened.
    var showsNote: Bool { self == .hidden || self == .unlocked }
}
