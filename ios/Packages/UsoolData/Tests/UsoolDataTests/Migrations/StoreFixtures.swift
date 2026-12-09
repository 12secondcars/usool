import Foundation
import SQLite3
import SwiftData
import Testing
@testable import UsoolData

/// A store written by a released schema and committed under `Tests/Migrations/Fixtures/V<major>.<minor>.<patch>/`:
/// `Usool.store` (one self-contained SQLite file) and `snapshot.json` (what the store holds, as the current
/// models read it after migration). Fixtures are frozen once their version ships; never rewrite a released one.
///
/// Adding V2: add `UsoolSchemaV2` and its stage to `UsoolMigrationPlan` and move the typealiases; update
/// `StoreSnapshot.capture` for the changed models and edit `V1.0.0/snapshot.json` by hand to say what V1 data
/// must look like after the stage (that edit is the review); add a `V2Seed` and write its fixture with
/// `TEST_RUNNER_USOOL_WRITE_STORE_FIXTURE=<…>/Fixtures/V2.0.0`. DB-2 then upgrades every committed store.
struct StoreFixture: Sendable, CustomTestStringConvertible {
    let version: String
    let directory: URL

    var store: URL { directory.appending(path: "Usool.store") }
    var snapshot: URL { directory.appending(path: "snapshot.json") }
    var testDescription: String { "V\(version)" }

    /// `<package>/Tests/Migrations/Fixtures`, found from this file's path (works on the simulator too).
    static let root: URL = {
        var url = URL(filePath: #filePath)
        for _ in 0..<3 {
            url.deleteLastPathComponent()
        }
        return url.appending(path: "Migrations/Fixtures", directoryHint: .isDirectory)
    }()

    static func folderName(_ version: Schema.Version) -> String {
        "V\(version.major).\(version.minor).\(version.patch)"
    }

    /// Every committed fixture, oldest first.
    static func all() throws -> [StoreFixture] {
        let folders = try FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]
        )
        return folders
            .filter { $0.lastPathComponent.hasPrefix("V") }
            .map { StoreFixture(version: String($0.lastPathComponent.dropFirst()), directory: $0) }
            .sorted { $0.version.compare($1.version, options: .numeric) == .orderedAscending }
    }

    func expectedSnapshot() throws -> StoreSnapshot {
        try JSONDecoder().decode(StoreSnapshot.self, from: Data(contentsOf: snapshot))
    }
}

/// Every row of every model, as sorted canonical strings, keyed by model name. Built from the *current* models,
/// so it shows what an old store's data looks like after migration. When a schema version changes a model, this
/// changes, and each older fixture's `snapshot.json` is updated by hand to say how its data should migrate.
struct StoreSnapshot: Codable, Equatable {
    var models: [String: [String]]

    @MainActor
    static func capture(_ container: ModelContainer) throws -> StoreSnapshot {
        let context = container.mainContext
        func rows<T: PersistentModel>(_ type: T.Type, _ row: (T) -> [String]) throws -> [String] {
            try context.fetch(FetchDescriptor<T>()).map { row($0).joined(separator: " | ") }.sorted()
        }
        return try StoreSnapshot(models: [
            "Profile": rows(Profile.self) { profile in
                [
                    profile.startPoint.text, profile.school, profile.intention.text,
                    profile.welcomeCompletedAt.seconds, profile.tourCompletedAt.seconds, profile.locationMode,
                    profile.placeName.text, profile.latitude.text, profile.longitude.text, profile.timeZoneId.text,
                    String(profile.calcMethod), profile.createdAt.seconds,
                ]
            },
            "LessonProgress": rows(LessonProgress.self) { progress in
                [
                    progress.lessonId, progress.status, progress.startedAt.seconds, progress.completedAt.seconds,
                    progress.lastBlockId.text, progress.contentVersion,
                ]
            },
            "CheckinAttempt": rows(CheckinAttempt.self) { attempt in
                [
                    attempt.lessonId, String(attempt.attemptNo), String(attempt.score), String(attempt.total),
                    attempt.answers.map(String.init).joined(separator: ","), attempt.createdAt.seconds,
                ]
            },
            "ReflectionNote": rows(ReflectionNote.self) { [$0.lessonId, $0.text, $0.updatedAt.seconds] },
            "PrayerLogEntry": rows(PrayerLogEntry.self) { [$0.date, $0.prayer, $0.markedAt.seconds] },
            "DhikrLog": rows(DhikrLog.self) { [$0.date, $0.kind, String($0.count)] },
            "HeartCheckin": rows(HeartCheckin.self) { [$0.state, $0.createdAt.seconds] },
            "PrayerTimesCache": rows(PrayerTimesCache.self) { cache in
                [
                    cache.date, cache.areaKey, String(cache.method), String(cache.school),
                    cache.payload.base64EncodedString(), cache.source, cache.fetchedAt.seconds,
                ]
            },
            "RemoteCache": rows(RemoteCache.self) { cache in
                [cache.key, cache.payload.base64EncodedString(), cache.fetchedAt.seconds, cache.expiresAt.seconds]
            },
            "NotificationSchedule": rows(NotificationSchedule.self) { [$0.prayer, $0.fireAt.seconds, $0.requestId] },
        ])
    }

    func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self) + Data("\n".utf8)
    }
}

private extension Optional where Wrapped: CustomStringConvertible {
    var text: String { map(\.description) ?? "nil" }
}

private extension Date {
    /// Seconds since 1970, exact for the whole-second values the seed uses.
    var seconds: String { String(timeIntervalSince1970) }
}

private extension Optional where Wrapped == Date {
    var seconds: String { map(\.seconds) ?? "nil" }
}

/// The data the V1 fixture holds: every model, written through `UsoolSchemaV1`'s own types (not the
/// current-version typealiases) so this keeps compiling, and keeps meaning V1, after V2 exists.
/// Values are neutral test data: no real person, no lesson text.
enum V1Seed {
    /// 29 Nov 2026, 06:00 in Toronto.
    static let start = Date(timeIntervalSince1970: 1_795_950_000)

    static func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    static func insert(into context: ModelContext) {
        context.insert(UsoolSchemaV1.Profile(
            startPoint: "months", school: "hanafi", intention: "fixture intention",
            welcomeCompletedAt: start, tourCompletedAt: at(60), locationMode: "device", placeName: "Toronto",
            latitude: 43.6532, longitude: -79.3832, timeZoneId: "America/Toronto", calcMethod: 2, createdAt: start
        ))
        context.insert(UsoolSchemaV1.LessonProgress(
            lessonId: "1.3", status: "completed", startedAt: at(120), completedAt: at(600),
            lastBlockId: "b12", contentVersion: "0.1.0"
        ))
        context.insert(UsoolSchemaV1.LessonProgress(
            lessonId: "1.4", status: "inProgress", startedAt: at(700), lastBlockId: "b3", contentVersion: "0.1.0"
        ))
        context.insert(UsoolSchemaV1.CheckinAttempt(
            lessonId: "1.3", attemptNo: 1, score: 2, total: 3, answers: [0, 2, 1], createdAt: at(650)
        ))
        context.insert(UsoolSchemaV1.ReflectionNote(lessonId: "1.3", text: "fixture note", updatedAt: at(660)))
        context.insert(UsoolSchemaV1.PrayerLogEntry(date: "2026-11-29", prayer: "fajr", markedAt: at(240)))
        context.insert(UsoolSchemaV1.PrayerLogEntry(date: "2026-11-29", prayer: "zuhr", markedAt: at(21_600)))
        context.insert(UsoolSchemaV1.DhikrLog(date: "2026-11-29", kind: "salawat", count: 33))
        context.insert(UsoolSchemaV1.HeartCheckin(state: "ease", createdAt: at(900)))
        context.insert(UsoolSchemaV1.PrayerTimesCache(
            date: "2026-11-29", areaKey: "43.65,-79.38", method: 2, school: 1,
            payload: Data(#"{"fajr":"06:04"}"#.utf8), source: "api", fetchedAt: start
        ))
        context.insert(UsoolSchemaV1.RemoteCache(
            key: "nisab.CAD", payload: Data("{}".utf8), fetchedAt: start, expiresAt: at(86_400)
        ))
        context.insert(UsoolSchemaV1.NotificationSchedule(
            prayer: "fajr", fireAt: at(86_400), requestId: "fajr-2026-11-30"
        ))
    }

    /// Writes a V1 store the way the V1 app does (SwiftData, WAL journal) in a work folder beside `url`, then
    /// copies it to `url` as one self-contained SQLite file.
    static func writeStore(at url: URL) throws {
        let work = url.deletingLastPathComponent().appending(path: "v1-work", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        let written = work.appending(path: url.lastPathComponent)
        let schema = Schema(versionedSchema: UsoolSchemaV1.self)
        let container = try ModelContainer(
            for: schema, configurations: ModelConfiguration(schema: schema, url: written)
        )
        let context = ModelContext(container)
        insert(into: context)
        try context.save()
        try SQLiteFile.standaloneCopy(of: written, to: url)
        try FileManager.default.removeItem(at: work)
    }
}

/// The V1 fixture as a killed app leaves it: in WAL mode, with one save (the reflection note's text) still only in
/// `Usool.store-wal`, and `Usool.store-shm` beside it. Losing the `-wal` loses that save, so a test that compares
/// with `expectedSnapshot()` proves the three files were kept together.
enum WALStore {
    static let noteText = "fixture note, saved since the last checkpoint"

    static func write(from fixture: StoreFixture, at url: URL) throws {
        // Core Data's table and column names for ReflectionNote.text; the V1 schema is frozen, so these are too.
        let change = "UPDATE ZREFLECTIONNOTE SET ZTEXT = '\(noteText)' WHERE ZLESSONID = '1.3';"
        try SQLiteFile.walModeCopy(of: fixture.store, to: url, applying: change)
    }

    static func expectedSnapshot(from fixture: StoreFixture) throws -> StoreSnapshot {
        var snapshot = try fixture.expectedSnapshot()
        let notes = snapshot.models["ReflectionNote"] ?? []
        let changed = notes.map { $0.replacingOccurrences(of: "1.3 | fixture note |", with: "1.3 | \(noteText) |") }
        guard changed != notes else { throw SQLiteFile.Failure(step: "expected snapshot", code: SQLITE_NOTFOUND) }
        snapshot.models["ReflectionNote"] = changed
        return snapshot
    }
}

/// SQLite's online backup, to turn a live WAL-mode store into one file. Core Data keeps its connection open,
/// so a checkpoint from outside can't switch the journal mode; the backup reads through the WAL instead.
enum SQLiteFile {
    struct Failure: Error, CustomStringConvertible {
        let step: String
        let code: Int32
        var description: String { "SQLite \(step) failed with code \(code)" }
    }

    static func standaloneCopy(of source: URL, to destination: URL) throws {
        try copyPages(of: source, to: destination)
        // Leaving WAL mode leaves an unused shared-memory index behind; nothing has the copy open any more.
        let index = URL(filePath: destination.path(percentEncoded: false) + "-shm")
        if FileManager.default.fileExists(atPath: index.path(percentEncoded: false)) {
            try FileManager.default.removeItem(at: index)
        }
    }

    /// Copies the one-file store at `source` to `destination` as the app leaves a store when it is killed after a
    /// save: in WAL mode, with `-wal` holding `change` (which must touch exactly one row) not yet checkpointed into
    /// the store file, and `-shm` beside it. The three files are copied while the connection that wrote them is
    /// still open, with automatic checkpoints off, because closing it would checkpoint the change into the store.
    static func walModeCopy(of source: URL, to destination: URL, applying change: String) throws {
        let work = destination.deletingLastPathComponent().appending(path: "wal-work", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }
        let written = work.appending(path: destination.lastPathComponent)
        try FileManager.default.copyItem(at: source, to: written)

        var database: OpaquePointer?
        defer { sqlite3_close(database) }
        let path = written.path(percentEncoded: false)
        try check("open", sqlite3_open_v2(path, &database, SQLITE_OPEN_READWRITE, nil))
        guard try journalMode(database, set: "WAL") == "wal" else {
            throw Failure(step: "journal_mode=WAL", code: SQLITE_BUSY)
        }
        try check("wal_autocheckpoint", sqlite3_exec(database, "PRAGMA wal_autocheckpoint=0;", nil, nil, nil))
        try check("change", sqlite3_exec(database, change, nil, nil, nil))
        guard sqlite3_changes(database) == 1 else { throw Failure(step: "change", code: SQLITE_NOTFOUND) }

        for suffix in ["", "-wal", "-shm"] {
            let file = URL(filePath: path + suffix)
            try Data(contentsOf: file).write(to: URL(filePath: destination.path(percentEncoded: false) + suffix))
        }
    }

    private static func copyPages(of source: URL, to destination: URL) throws {
        var from: OpaquePointer?
        var into: OpaquePointer?
        defer {
            sqlite3_close(from)
            sqlite3_close(into)
        }
        try check("open source", sqlite3_open_v2(source.path(percentEncoded: false), &from, SQLITE_OPEN_READONLY, nil))
        let create = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
        try check("open destination", sqlite3_open_v2(destination.path(percentEncoded: false), &into, create, nil))
        guard let backup = sqlite3_backup_init(into, "main", from, "main") else {
            throw Failure(step: "backup init", code: sqlite3_errcode(into))
        }
        let copied = sqlite3_backup_step(backup, -1)
        try check("backup finish", sqlite3_backup_finish(backup))
        guard copied == SQLITE_DONE else { throw Failure(step: "backup step", code: copied) }
        guard try journalMode(into, set: "DELETE") == "delete" else {
            throw Failure(step: "journal_mode=DELETE", code: SQLITE_BUSY)
        }
    }

    private static func journalMode(_ database: OpaquePointer?, set mode: String) throws -> String {
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        try check("prepare", sqlite3_prepare_v2(database, "PRAGMA journal_mode=\(mode);", -1, &statement, nil))
        guard sqlite3_step(statement) == SQLITE_ROW, let text = sqlite3_column_text(statement, 0) else {
            throw Failure(step: "journal_mode", code: sqlite3_errcode(database))
        }
        return String(cString: text)
    }

    private static func check(_ step: String, _ code: Int32) throws {
        guard code == SQLITE_OK else { throw Failure(step: step, code: code) }
    }
}

/// A scratch folder for one test, removed afterwards.
struct ScratchDirectory: ~Copyable {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appending(path: "UsoolMigrationTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }
}

/// The bytes of a store's files (`Usool.store`, `-wal`, `-shm`) that exist, by file name.
func storeFiles(_ url: URL) throws -> [String: Data] {
    var files: [String: Data] = [:]
    for suffix in ["", "-wal", "-shm"] {
        let file = URL(filePath: url.path(percentEncoded: false) + suffix)
        if FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) {
            files[file.lastPathComponent] = try Data(contentsOf: file)
        }
    }
    return files
}

/// Every file name in a folder, for "nothing else was left behind".
func filesIn(_ directory: URL) throws -> [String] {
    try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false)).sorted()
}
