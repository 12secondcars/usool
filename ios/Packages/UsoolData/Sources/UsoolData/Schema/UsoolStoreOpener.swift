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
        /// Putting back the backup that an earlier, unfinished open left behind, or reading its marker.
        case restoreEarlierBackup
        /// Removing a backup folder that has no completion marker: a copy that a kill cut short, or what is left of
        /// a backup being removed. The store's own files are not touched.
        case discardUnfinishedBackup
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

/// Opens the on-disk store with the migration plan so that a failure, or a kill at any step, can never cost the user
/// their data. The store's files (`.store`, `-wal`, `-shm`) move as one unit; `StoreBackup` says how a copy of them
/// is made, trusted and put back.
///
/// 1. A backup folder from an earlier launch means that launch was cut short. With its completion marker, the
///    store's files may be half migrated: put the backup back, carrying on if an earlier try was cut short too.
///    Without the marker, the store's files are the real ones: remove the folder and leave them alone.
/// 2. Copy the unit into `backupDirectory(for:)`, then write the marker.
/// 3. Open the container, which runs any pending migration stage.
/// 4. Success: remove the backup, marker first, and return `.readWrite`. Failure: put the backup back byte for byte,
///    report the failure and return `.readOnly` with an in-memory container. Nothing on disk changes, so a later
///    app version with a fixed stage can still migrate the same store.
///
/// The app calls this once at launch with `UsoolModelContainer.defaultStoreURL()`. DB-2 and DB-3 test it; the DB-3
/// kill tests stop it before every step and relaunch.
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

    /// Throws only if even the in-memory fallback can't be made. Tests inject `disk` to stop the opener at any step,
    /// and `protection` to check the class it sets.
    static func open(
        at url: URL,
        schema: Schema,
        plan: any SchemaMigrationPlan.Type,
        disk: some StoreDisk = LiveStoreDisk(),
        protection: some FileProtectionControl = LiveFileProtection(),
        report: (StoreOpenFailure) -> Void
    ) throws -> OpenedStore {
        let backup = StoreBackup(store: url, folder: backupDirectory(for: url), disk: disk, protection: protection)
        func readOnly(_ step: StoreOpenFailure.Step, _ error: any Error) throws -> OpenedStore {
            let failure = StoreOpenFailure(step, error)
            report(failure)
            return OpenedStore(container: try UsoolModelContainer.fallback(schema: schema), mode: .readOnly(failure))
        }

        switch backup.state {
        case .complete:
            do { try backup.restore() } catch { return try readOnly(.restoreEarlierBackup, error) }
        case .unfinished:
            do { try backup.discard() } catch { return try readOnly(.discardUnfinishedBackup, error) }
        case .absent:
            break
        }
        do {
            try backup.make()
        } catch {
            // The store's files are untouched, so whatever this leaves is safe at the next launch: a folder without
            // the marker is removed, and one with it holds copies of these same files.
            try? backup.discard()
            return try readOnly(.backUp, error)
        }

        let container: ModelContainer
        do {
            container = try disk.openStore {
                try UsoolModelContainer.onDisk(url: url, schema: schema, plan: plan, protection: protection)
            }
        } catch {
            do {
                try backup.restore()
            } catch let restoreError {
                report(StoreOpenFailure(.openAndMigrate, error))
                return try readOnly(.restoreAfterFailure, restoreError)
            }
            return try readOnly(.openAndMigrate, error)
        }

        do {
            try backup.discard()
        } catch {
            // If the marker is still there, the next launch would put the backup back over this session's saves.
            return try readOnly(.discardBackup, error)
        }
        return OpenedStore(container: container, mode: .readWrite)
    }
}
