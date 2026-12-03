import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// QA §4.7 DB-2 and DB-3 (G1-46): every committed store from a released schema opens with the current
/// migration plan and keeps its data, and a failed open or migration leaves the old store exactly as it was
/// while the app carries on read-only (ARCHITECTURE §10).
@MainActor
struct MigrationTests {
    /// Collects what the opener reports (in the app, to Sentry).
    private final class Reports: @unchecked Sendable {
        private let lock = NSLock()
        private var items: [StoreOpenFailure] = []
        func add(_ failure: StoreOpenFailure) { lock.withLock { items.append(failure) } }
        var all: [StoreOpenFailure] { lock.withLock { items } }
    }

    private func v1Fixture() throws -> StoreFixture {
        try #require(try StoreFixture.all().first { $0.version == "1.0.0" }, "the V1 store fixture is committed")
    }

    private func expectReadOnlyFallback(_ opened: OpenedStore, step: StoreOpenFailure.Step) {
        guard case let .readOnly(failure) = opened.mode else {
            Issue.record("expected read-only mode, got \(opened.mode)")
            return
        }
        #expect(failure.step == step)
        let configurations = opened.container.configurations
        #expect(configurations.count == 1)
        #expect(configurations.allSatisfy { $0.isStoredInMemoryOnly }, "nothing from a read-only session reaches disk")
    }

    // MARK: DB-2

    @Test("DB-2 every schema in the migration plan has a committed store fixture")
    func everySchemaHasAFixture() throws {
        let committed = try StoreFixture.all().map(\.testDescription)
        let released = UsoolMigrationPlan.schemas.map { StoreFixture.folderName($0.versionIdentifier) }
        #expect(committed == released)
    }

    @Test(
        "DB-2 every committed store opens with the current migration plan and keeps its data",
        arguments: try StoreFixture.all()
    )
    func committedStoreUpgrades(_ fixture: StoreFixture) throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        try FileManager.default.copyItem(at: fixture.store, to: url)
        let reports = Reports()

        let opened = try UsoolStoreOpener.open(at: url) { reports.add($0) }

        #expect(opened.mode == .readWrite)
        #expect(reports.all.isEmpty)
        #expect(try StoreSnapshot.capture(opened.container) == fixture.expectedSnapshot())
        let backup = UsoolStoreOpener.backupDirectory(for: url)
        #expect(!FileManager.default.fileExists(atPath: backup.path(percentEncoded: false)))
    }

    /// Also writes the committed fixture when `USOOL_WRITE_STORE_FIXTURE` names a folder (on the simulator,
    /// `TEST_RUNNER_USOOL_WRITE_STORE_FIXTURE`). Only for the version being released; released fixtures are frozen.
    @Test("DB-2 a store written by UsoolSchemaV1 today opens with the current plan and matches the V1 fixture")
    func freshV1StoreMatchesTheFixture() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        try V1Seed.writeStore(at: url)
        let written = try Data(contentsOf: url)
        #expect(try storeFiles(url).keys.sorted() == ["Usool.store"], "the write-ahead log is folded in")

        let opened = try UsoolStoreOpener.open(at: url)
        #expect(opened.mode == .readWrite)
        let snapshot = try StoreSnapshot.capture(opened.container)
        #expect(snapshot.models.values.allSatisfy { !$0.isEmpty }, "the seed writes every model")

        if let folder = ProcessInfo.processInfo.environment["USOOL_WRITE_STORE_FIXTURE"] {
            let directory = URL(filePath: folder, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try written.write(to: directory.appending(path: "Usool.store"))
            try snapshot.json().write(to: directory.appending(path: "snapshot.json"))
        }
        #expect(try snapshot == v1Fixture().expectedSnapshot())
    }

    // MARK: DB-3

    @Test("DB-3 a failed migration stage leaves the old store byte for byte and the app opens read-only")
    func failedMigrationKeepsTheOldStore() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        try FileManager.default.copyItem(at: v1Fixture().store, to: url)
        let before = try storeFiles(url)
        let reports = Reports()
        let runsBefore = FailingMigrationPlan.runs.total

        let opened = try UsoolStoreOpener.open(
            at: url,
            schema: Schema(versionedSchema: FailingSchemaV2.self),
            plan: FailingMigrationPlan.self
        ) { reports.add($0) }

        #expect(FailingMigrationPlan.runs.total > runsBefore, "the V1 to V2 stage ran and threw")
        expectReadOnlyFallback(opened, step: .openAndMigrate)
        #expect(reports.all.map(\.step) == [.openAndMigrate])
        #expect(try storeFiles(url) == before)
        #expect(try filesIn(scratch.url) == ["Usool.store"])

        let reopened = try UsoolStoreOpener.open(at: url)
        #expect(reopened.mode == .readWrite)
        #expect(try StoreSnapshot.capture(reopened.container) == v1Fixture().expectedSnapshot())
    }

    @Test("DB-3 a corrupted store is left exactly as it was and the app opens read-only")
    func corruptedStoreIsLeftIntact() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        var bytes = try Data(contentsOf: v1Fixture().store)
        bytes.replaceSubrange(0..<100, with: Data(repeating: 0xA5, count: 100))
        try bytes.write(to: url)
        let reports = Reports()

        let opened = try UsoolStoreOpener.open(at: url) { reports.add($0) }

        expectReadOnlyFallback(opened, step: .openAndMigrate)
        #expect(reports.all.count == 1)
        #expect(try storeFiles(url) == ["Usool.store": bytes])
        #expect(try filesIn(scratch.url) == ["Usool.store"])
    }

    @Test("DB-3 a backup left by an open that never finished is put back before the next try")
    func unfinishedOpenIsRolledBack() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        let backup = UsoolStoreOpener.backupDirectory(for: url)
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: v1Fixture().store, to: backup.appending(path: "Usool.store"))
        // An open that got as far as migrating had finished its backup, so the backup has its completion marker.
        let marker = try StoreBackupMarker(files: ["Usool.store"]).encoded()
        try marker.write(to: backup.appending(path: StoreBackupMarker.fileName))
        try Data(repeating: 0x5A, count: 4096).write(to: url)
        let reports = Reports()

        let opened = try UsoolStoreOpener.open(at: url) { reports.add($0) }

        #expect(opened.mode == .readWrite)
        #expect(reports.all.isEmpty)
        #expect(try StoreSnapshot.capture(opened.container) == v1Fixture().expectedSnapshot())
        #expect(!FileManager.default.fileExists(atPath: backup.path(percentEncoded: false)))
    }

    @Test("A first launch creates the store, keeps what is saved and leaves no backup behind")
    func firstLaunchCreatesTheStore() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool/Usool.store")
        let reports = Reports()

        let opened = try UsoolStoreOpener.open(at: url) { reports.add($0) }
        #expect(opened.mode == .readWrite)
        opened.container.mainContext.insert(HeartCheckin(state: "obey", createdAt: V1Seed.start))
        try opened.container.mainContext.save()

        let reopened = try UsoolStoreOpener.open(at: url) { reports.add($0) }
        #expect(reopened.mode == .readWrite)
        #expect(try reopened.container.mainContext.fetchCount(FetchDescriptor<HeartCheckin>()) == 1)
        #expect(reports.all.isEmpty)
        let backup = UsoolStoreOpener.backupDirectory(for: url)
        #expect(!FileManager.default.fileExists(atPath: backup.path(percentEncoded: false)))
    }
}
