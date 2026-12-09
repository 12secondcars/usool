import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// Whether launch 1's migration stage throws or runs.
enum Migration: Sendable, CustomTestStringConvertible {
    case fails
    case succeeds

    var schema: Schema {
        switch self {
        case .fails: Schema(versionedSchema: FailingSchemaV2.self)
        case .succeeds: UsoolModelContainer.schema
        }
    }

    var plan: any SchemaMigrationPlan.Type {
        switch self {
        case .fails: FailingMigrationPlan.self
        case .succeeds: UsoolMigrationPlan.self
        }
    }

    var testDescription: String { self == .fails ? "the migration fails" : "the migration succeeds" }
}

/// One place a kill can land, by name.
struct KillPoint: Sendable, CustomTestStringConvertible {
    let name: String
    let migration: Migration
    let kill: KillableDisk.Kill

    init(_ name: String, _ migration: Migration, _ kill: KillableDisk.Kill) {
        self.name = name
        self.migration = migration
        self.kill = kill
    }

    var testDescription: String { name }
}

/// QA §4.7 DB-3 (G1-46, second doubt review): the store's three files are one unit, and the opener keeps them
/// whole however its own work is cut short. Each kill test runs launch 1 on the V1 store in WAL mode (so the unit
/// has all three files and the `-wal` holds a save), stops it at one step as a kill would, then relaunches with the
/// app's own opener and checks every row, the save in the `-wal` included.
@MainActor
struct StoreOpenerCrashTests {
    typealias Paths = KillPaths

    private func v1Fixture() throws -> StoreFixture {
        try #require(try StoreFixture.all().first { $0.version == "1.0.0" }, "the V1 store fixture is committed")
    }

    nonisolated private static func copy(_ name: String) -> DiskStep { .copy(name, into: Paths.inBackup(name)) }
    nonisolated private static func moveBack(_ name: String) -> DiskStep { .move(Paths.inBackup(name), onto: name) }

    /// Copy-aside: the folder, each file of the unit, then the marker last.
    nonisolated private static let backUpSteps: [DiskStep] = [
        .makeFolder(Paths.backupFolder), copy(Paths.store), copy(Paths.wal), copy(Paths.shm), .write(Paths.marker),
    ]

    /// Cleanup: the marker first, so a backup is never trusted once its removal has begun.
    nonisolated private static let cleanupSteps: [DiskStep] = [.remove(Paths.marker), .remove(Paths.backupFolder)]

    /// Every kill point the packet names, in the order a launch reaches them.
    nonisolated static let killPoints: [KillPoint] = [
        KillPoint("before the backup folder is made", .fails, .before(.makeFolder(Paths.backupFolder))),
        KillPoint("after the folder is made, before any copy", .fails, .after(.makeFolder(Paths.backupFolder))),
        KillPoint("between copying the store and its -wal", .fails, .after(copy(Paths.store))),
        KillPoint("between copying the -wal and the -shm", .fails, .after(copy(Paths.wal))),
        KillPoint("after the last copy, before the marker", .fails, .after(copy(Paths.shm))),
        KillPoint("after the marker, before the migration", .fails, .after(.write(Paths.marker))),
        KillPoint("during the migration, with the store half rewritten", .fails, .duringOpen),
        KillPoint("after the migration failed, before the restore", .fails, .after(.openStore)),
        KillPoint("between removing the failed store and moving its copy back", .fails, .after(.remove(Paths.store))),
        KillPoint("between moving back the store and its -wal", .fails, .after(moveBack(Paths.store))),
        KillPoint("between moving back the -wal and the -shm", .fails, .after(moveBack(Paths.wal))),
        KillPoint("after the last move back, before cleanup", .fails, .after(moveBack(Paths.shm))),
        KillPoint("after the restore removed the marker, before the folder", .fails, .after(.remove(Paths.marker))),
        KillPoint("after a successful migration, before cleanup", .succeeds, .after(.openStore)),
        KillPoint("after a successful migration removed the marker", .succeeds, .after(.remove(Paths.marker))),
    ]

    // MARK: The unit, in WAL mode

    @Test("DB-3 a store in WAL mode with a live -wal survives a failed migration byte for byte")
    func walModeStoreSurvivesAFailedMigration() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        try WALStore.write(from: v1Fixture(), at: url)
        let before = try storeFiles(url)
        #expect(before.keys.sorted() == ["Usool.store", "Usool.store-shm", "Usool.store-wal"])
        #expect((before["Usool.store-wal"]?.count ?? 0) > 32, "the -wal holds at least one frame past its header")
        var failures: [StoreOpenFailure] = []

        let opened = try UsoolStoreOpener.open(
            at: url,
            schema: Schema(versionedSchema: FailingSchemaV2.self),
            plan: FailingMigrationPlan.self
        ) { failures.append($0) }

        #expect(opened.mode != .readWrite)
        #expect(failures.map(\.step) == [.openAndMigrate])
        #expect(try storeFiles(url) == before)
        #expect(try filesIn(scratch.url) == ["Usool.store", "Usool.store-shm", "Usool.store-wal"])

        let reopened = try UsoolStoreOpener.open(at: url)
        #expect(reopened.mode == .readWrite)
        #expect(try StoreSnapshot.capture(reopened.container) == WALStore.expectedSnapshot(from: v1Fixture()))
    }

    // MARK: The order of the steps

    @Test(
        "DB-3 copy-aside writes the marker last and cleanup removes it first",
        arguments: [Migration.succeeds, .fails]
    )
    func stepOrder(_ migration: Migration) throws {
        let steps = try stepsOfAWholeLaunch(migration)

        switch migration {
        case .succeeds:
            #expect(steps == Self.backUpSteps + [.openStore] + Self.cleanupSteps)
        case .fails:
            // Whether the failed open left a -wal or -shm to remove first is up to Core Data; every other step is
            // fixed, and a file is only ever removed just before its copy is moved onto it.
            let restore = [Self.moveBack(Paths.store), Self.moveBack(Paths.wal), Self.moveBack(Paths.shm)]
            #expect(steps.filter { !Self.isLiveRemoval($0) } == Self.backUpSteps + [.openStore] + restore
                + Self.cleanupSteps)
            for (index, step) in steps.enumerated() where Self.isLiveRemoval(step) {
                guard case let .remove(name) = step else { continue }
                #expect(index + 1 < steps.count && steps[index + 1] == Self.moveBack(name), "\(step)")
            }
        }
    }

    // MARK: Kills

    @Test(
        "DB-3 a kill at a named step, then a relaunch: every row is kept and no backup is left",
        arguments: killPoints
    )
    func killAtANamedStep(_ point: KillPoint) throws {
        try killThenRelaunch(point.migration, point.kill, point.name)
    }

    @Test("DB-3 a kill before any one step of the opener, then a relaunch: every row is kept", arguments: [
        Migration.fails, .succeeds,
    ])
    func killBeforeEveryStep(_ migration: Migration) throws {
        let steps = try stepsOfAWholeLaunch(migration)
        #expect(steps.count >= Self.backUpSteps.count + 1 + Self.cleanupSteps.count)
        for index in steps.indices {
            try killThenRelaunch(migration, .beforeStep(index), "kill before step \(index): \(steps[index])")
        }
    }

    @Test("DB-3 killed after every few steps, launch after launch, the store is whole once a launch finishes",
          arguments: 1...4)
    func killedOverAndOver(_ stepsPerLaunch: Int) throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        try WALStore.write(from: v1Fixture(), at: url)
        let journal = DiskJournal()
        var launches: [KillableDisk] = []

        let first = KillableDisk(folder: scratch.url, kill: .duringOpen, journal: journal)
        try launch(url, .fails, first)
        launches.append(first)
        for _ in 0..<8 {
            let disk = KillableDisk(folder: scratch.url, kill: .beforeStep(stepsPerLaunch), journal: journal)
            try launch(url, .succeeds, disk)
            launches.append(disk)
        }

        try withExtendedLifetime(launches) {
            try expectRelaunchKeepsEveryRow(url, folder: scratch.url, journal: journal, label: "\(stepsPerLaunch)")
        }
    }

    @Test("DB-3 a restore after a kill mid-migration puts the unit back byte for byte, extra -wal removed",
          arguments: [true, false])
    func restoreIsExact(walMode: Bool) throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        if walMode {
            try WALStore.write(from: v1Fixture(), at: url)
        } else {
            try FileManager.default.copyItem(at: v1Fixture().store, to: url)
        }
        let before = try storeFiles(url)
        let journal = DiskJournal()
        let first = KillableDisk(folder: scratch.url, kill: .duringOpen, journal: journal)
        try launch(url, .fails, first)
        #expect(try storeFiles(url) != before, "the kill left the store half rewritten")

        // The relaunch stops just after the restore, before it backs up again.
        let second = KillableDisk(folder: scratch.url, kill: .after(.remove(Paths.backupFolder)), journal: journal)
        try launch(url, .succeeds, second)

        #expect(second.wasKilled)
        #expect(try storeFiles(url) == before)
        #expect(try filesIn(scratch.url) == before.keys.sorted())
        #expect(journal.violations.isEmpty, "\(journal.violations)")
    }

    // MARK: A folder without its marker

    @Test("DB-3 a backup folder without its marker is removed and never put back, even when it holds a whole copy")
    func unmarkedCopyIsNeverPutBack() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        try WALStore.write(from: v1Fixture(), at: url)
        let backup = UsoolStoreOpener.backupDirectory(for: url)
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)
        // An older copy of the store: putting it back would lose the save in the live -wal.
        try FileManager.default.copyItem(at: v1Fixture().store, to: backup.appending(path: Paths.store))
        var failures: [StoreOpenFailure] = []

        let opened = try UsoolStoreOpener.open(at: url) { failures.append($0) }

        #expect(failures.isEmpty)
        #expect(opened.mode == .readWrite)
        #expect(try StoreSnapshot.capture(opened.container) == WALStore.expectedSnapshot(from: v1Fixture()))
        #expect(!FileManager.default.fileExists(atPath: backup.path(percentEncoded: false)))
    }

    @Test("DB-3 a marker that can't be read leaves every file where it is and opens read-only")
    func unreadableMarkerTouchesNothing() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        try WALStore.write(from: v1Fixture(), at: url)
        let backup = UsoolStoreOpener.backupDirectory(for: url)
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: v1Fixture().store, to: backup.appending(path: Paths.store))
        try Data(#"{"format":99,"files":["Usool.store"]}"#.utf8).write(to: backup.appending(path: "backup-complete"))
        let before = try storeFiles(url)
        let backupBefore = try filesIn(backup)
        var failures: [StoreOpenFailure] = []

        let opened = try UsoolStoreOpener.open(at: url) { failures.append($0) }

        #expect(failures.map(\.step) == [.restoreEarlierBackup])
        #expect(opened.mode != .readWrite)
        #expect(try storeFiles(url) == before)
        #expect(try filesIn(backup) == backupBefore)
    }

    // MARK: Protection

    @Test("DB-3 the backup folder and every file in it get .complete through the protection seam")
    func backupIsProtected() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        try WALStore.write(from: v1Fixture(), at: url)
        let fake = FakeProtection(remembers: true)
        let disk = KillableDisk(folder: scratch.url)

        let opened = try UsoolStoreOpener.open(
            at: url, schema: UsoolModelContainer.schema, plan: UsoolMigrationPlan.self, disk: disk, protection: fake
        ) { _ in }

        #expect(opened.mode == .readWrite)
        let folder = UsoolStoreOpener.backupDirectory(for: url)
        let made = [folder] + [Paths.store, Paths.wal, Paths.shm, "backup-complete"].map { folder.appending(path: $0) }
        #expect(Array(disk.steps.prefix(5)) == Self.backUpSteps, "these are every path the backup made")
        for path in made.map({ $0.path(percentEncoded: false) }) {
            #expect(fake.protection(atPath: path) == .complete, "\(path)")
        }
    }

    // MARK: Helpers

    nonisolated private static func isLiveRemoval(_ step: DiskStep) -> Bool {
        guard case let .remove(path) = step else { return false }
        return [Paths.store, Paths.wal, Paths.shm].contains(path)
    }

    /// One launch through the opener on `disk`. `.succeeds` is the app's own schema and plan.
    @discardableResult
    private func launch(
        _ url: URL, _ migration: Migration, _ disk: KillableDisk, report: (StoreOpenFailure) -> Void = { _ in }
    ) throws -> OpenedStore {
        try UsoolStoreOpener.open(at: url, schema: migration.schema, plan: migration.plan, disk: disk, report: report)
    }

    /// The steps one launch takes when nothing stops it.
    private func stepsOfAWholeLaunch(_ migration: Migration) throws -> [DiskStep] {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        try WALStore.write(from: v1Fixture(), at: url)
        let disk = KillableDisk(folder: scratch.url)
        try launch(url, migration, disk)
        return disk.steps
    }

    /// Launch 1 is stopped by `kill`; launch 2 runs the app's opener to the end.
    private func killThenRelaunch(_ migration: Migration, _ kill: KillableDisk.Kill, _ label: String) throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: Paths.store)
        try WALStore.write(from: v1Fixture(), at: url)
        let journal = DiskJournal()
        let killed = KillableDisk(folder: scratch.url, kill: kill, journal: journal)

        try launch(url, migration, killed)
        #expect(killed.wasKilled, "\(label): the kill point was reached")

        try withExtendedLifetime(killed) {
            try expectRelaunchKeepsEveryRow(url, folder: scratch.url, journal: journal, label: label)
        }
    }

    private func expectRelaunchKeepsEveryRow(
        _ url: URL, folder: URL, journal: DiskJournal, label: String
    ) throws {
        var failures: [StoreOpenFailure] = []
        let disk = KillableDisk(folder: folder, journal: journal)

        let opened = try launch(url, .succeeds, disk) { failures.append($0) }

        #expect(failures.isEmpty, "\(label): \(failures)")
        #expect(opened.mode == .readWrite, "\(label)")
        let expected = try WALStore.expectedSnapshot(from: v1Fixture())
        #expect(try StoreSnapshot.capture(opened.container) == expected, "\(label)")
        let backup = UsoolStoreOpener.backupDirectory(for: url).path(percentEncoded: false)
        #expect(!FileManager.default.fileExists(atPath: backup), "\(label): no backup is left")
        #expect(journal.violations.isEmpty, "\(label): \(journal.violations)")
    }
}
