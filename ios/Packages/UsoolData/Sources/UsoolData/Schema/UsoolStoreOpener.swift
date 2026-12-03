import Foundation
import SwiftData

/// How the app's store came up at launch.
public enum StoreMode: Equatable, Sendable {
    case readWrite
    /// Opening or migrating the store failed. Its files are exactly as they were before the attempt. The container
    /// is empty and in memory, so nothing saved this session is kept: the app shows content read-only and offers
    /// no saving (ARCHITECTURE §10). The next launch tries the store again.
    case readOnly(StoreOpenFailure)
}

public struct OpenedStore: Sendable {
    public let container: ModelContainer
    public let mode: StoreMode
}

/// Why the store opened read-only. Holds an error domain and code only, never a path or user data, so it can be
/// sent to Sentry as it is.
public struct StoreOpenFailure: Error, Equatable, Sendable, CustomStringConvertible {
    public enum Step: String, Sendable {
        /// Putting back the backup that an earlier, unfinished open left behind.
        case restoreEarlierBackup
        /// Copying the store aside before opening it.
        case backUp
        /// Opening the store, including every pending migration stage.
        case openAndMigrate
        /// Putting the old store back after a failed open. The backup stays for the next launch.
        case restoreAfterFailure
        /// Removing the backup after a successful open.
        case discardBackup
    }

    public let step: Step
    public let domain: String
    public let code: Int

    init(_ step: Step, _ error: any Error) {
        let error = error as NSError
        self.step = step
        domain = error.domain
        code = error.code
    }

    public var description: String { "store \(step.rawValue) failed: \(domain) \(code)" }
}

/// Opens the on-disk store with the migration plan so that a failure can never cost the user their data.
///
/// 1. If a backup from an earlier open is still there, that open never finished (the app was killed mid-migration):
///    put the backup back first.
/// 2. Copy the store's files (`.store`, `-wal`, `-shm`) into `backupDirectory(for:)`.
/// 3. Open the container, which runs any pending migration stage.
/// 4. Success: delete the backup and return `.readWrite`. Failure: put the backup back byte for byte, report the
///    failure and return `.readOnly` with an in-memory container. Nothing on disk changes, so a later app version
///    with a fixed stage can still migrate the same store.
///
/// The app calls this once at launch with `UsoolModelContainer.defaultStoreURL()`; DB-2 and DB-3 test it.
public enum UsoolStoreOpener {
    public static func open(
        at url: URL,
        report: (StoreOpenFailure) -> Void = { _ in }
    ) throws -> OpenedStore {
        try open(at: url, schema: UsoolModelContainer.schema, plan: UsoolMigrationPlan.self, report: report)
    }

    /// Where the store's files wait while it opens: `<store>.migration-backup/` beside the store.
    public static func backupDirectory(for url: URL) -> URL {
        url.deletingLastPathComponent()
            .appending(path: "\(url.lastPathComponent).migration-backup", directoryHint: .isDirectory)
    }

    /// Throws only if even the in-memory fallback can't be made.
    static func open(
        at url: URL,
        schema: Schema,
        plan: any SchemaMigrationPlan.Type,
        report: (StoreOpenFailure) -> Void
    ) throws -> OpenedStore {
        let files = StoreFiles(store: url, backup: backupDirectory(for: url))
        func readOnly(_ step: StoreOpenFailure.Step, _ error: any Error) throws -> OpenedStore {
            let failure = StoreOpenFailure(step, error)
            report(failure)
            return OpenedStore(container: try UsoolModelContainer.fallback(schema: schema), mode: .readOnly(failure))
        }

        if files.hasBackup {
            do { try files.restoreBackup() } catch { return try readOnly(.restoreEarlierBackup, error) }
        }
        do {
            try files.backUp()
        } catch {
            try? files.discardBackup()
            return try readOnly(.backUp, error)
        }

        let container: ModelContainer
        do {
            container = try UsoolModelContainer.onDisk(url: url, schema: schema, plan: plan)
        } catch {
            do {
                try files.restoreBackup()
            } catch let restoreError {
                report(StoreOpenFailure(.openAndMigrate, error))
                return try readOnly(.restoreAfterFailure, restoreError)
            }
            return try readOnly(.openAndMigrate, error)
        }

        do {
            try files.discardBackup()
        } catch {
            // A backup left in place would be restored over this session's saves at the next launch.
            return try readOnly(.discardBackup, error)
        }
        return OpenedStore(container: container, mode: .readWrite)
    }
}

/// A store's files and its backup folder.
private struct StoreFiles {
    let store: URL
    let backup: URL

    private var manager: FileManager { .default }

    /// The SQLite file and its write-ahead log and shared-memory index.
    private var files: [URL] {
        ["", "-wal", "-shm"].map { URL(filePath: store.path(percentEncoded: false) + $0) }
    }

    var hasBackup: Bool { exists(backup) }

    func backUp() throws {
        try manager.createDirectory(
            at: backup,
            withIntermediateDirectories: true,
            attributes: [.protectionKey: UsoolModelContainer.storeProtection]
        )
        for file in files where exists(file) {
            try manager.copyItem(at: file, to: saved(file))
        }
    }

    /// Makes the store's files exactly what the backup holds (none, if there was no store), then drops the backup.
    func restoreBackup() throws {
        for file in files where exists(file) {
            try manager.removeItem(at: file)
        }
        for file in files where exists(saved(file)) {
            try manager.moveItem(at: saved(file), to: file)
        }
        try manager.removeItem(at: backup)
    }

    func discardBackup() throws {
        try manager.removeItem(at: backup)
    }

    private func saved(_ file: URL) -> URL {
        backup.appending(path: file.lastPathComponent)
    }

    private func exists(_ url: URL) -> Bool {
        manager.fileExists(atPath: url.path(percentEncoded: false))
    }
}
