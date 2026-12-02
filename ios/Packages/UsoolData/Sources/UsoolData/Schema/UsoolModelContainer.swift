import Foundation
import SwiftData

/// Builds the app's one `ModelContainer` with the current schema and the migration plan.
public enum UsoolModelContainer {
    static var schema: Schema {
        Schema(versionedSchema: UsoolSchemaV1.self)
    }

    /// `Application Support/Usool/Usool.store`.
    public static func defaultStoreURL() throws -> URL {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return support.appending(path: "Usool", directoryHint: .isDirectory).appending(path: "Usool.store")
    }

    /// The store's Data Protection class: unreadable while the phone is locked.
    public static let storeProtection = FileProtectionType.complete

    /// The on-disk store. Its folder and files use `storeProtection`.
    public static func onDisk(url: URL) throws -> ModelContainer {
        let directory = url.deletingLastPathComponent()
        let protection: [FileAttributeKey: Any] = [.protectionKey: storeProtection]
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true, attributes: protection
        )
        try FileManager.default.setAttributes(protection, ofItemAtPath: directory.path())

        let configuration = ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(
            for: schema, migrationPlan: UsoolMigrationPlan.self, configurations: configuration
        )
        for suffix in ["", "-wal", "-shm"] {
            let path = url.path() + suffix
            if FileManager.default.fileExists(atPath: path) {
                try FileManager.default.setAttributes(protection, ofItemAtPath: path)
            }
        }
        return container
    }

    /// A store that lives only in memory: previews, tests and the read-only fallback.
    public static func inMemory() throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, migrationPlan: UsoolMigrationPlan.self, configurations: configuration)
    }
}
