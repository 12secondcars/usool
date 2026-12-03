import Foundation
import SwiftData
import Testing
@testable import UsoolData

/// Red tests from the second doubt review (G1-46). Each one is a defect for the owner to fix; never skip or loosen it.
@MainActor
struct Doubt2StoreOpenerTests {
    private func v1Fixture() throws -> StoreFixture {
        try #require(try StoreFixture.all().first { $0.version == "1.0.0" }, "the V1 store fixture is committed")
    }

    /// `UsoolStoreOpener` treats any backup folder it finds at launch as a complete copy and puts it back over the
    /// store. Two kills leave the folder there but empty: after `backUp` makes the folder and before the first copy,
    /// and after `restoreBackup` has moved every file back and before it removes the folder. The next launch then
    /// deletes the store's files, restores nothing, and opens a new empty store read-write: every lesson, note and
    /// setting is gone, with nothing reported. (A kill between copying `.store` and `-wal` does the same to the
    /// write-ahead log, and with it every save since the last checkpoint.) The opener's doc says "a failure can never
    /// cost the user their data".
    @Test("DB-3 doubt2: a backup folder a kill left empty is not put back over the store, so its data is kept")
    func emptyBackupLeftByAKillKeepsTheStore() throws {
        let scratch = try ScratchDirectory()
        let url = scratch.url.appending(path: "Usool.store")
        try FileManager.default.copyItem(at: v1Fixture().store, to: url)
        let backup = UsoolStoreOpener.backupDirectory(for: url)
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)

        let opened = try UsoolStoreOpener.open(at: url)

        let kept = try StoreSnapshot.capture(opened.container)
        let expected = try v1Fixture().expectedSnapshot()
        let rows = kept.models.values.map(\.count).reduce(0, +)
        #expect(kept == expected, "the store came back with \(rows) rows, mode \(opened.mode)")
    }
}
