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
    /// At launch the app opens it through `UsoolStoreOpener`, which keeps the old store if a migration fails.
    public static func onDisk(
        url: URL,
        protection control: some FileProtectionControl = LiveFileProtection()
    ) throws -> ModelContainer {
        try onDisk(url: url, schema: schema, plan: UsoolMigrationPlan.self, protection: control)
    }

    /// `onDisk(url:)` with the schema and plan injected, so DB-3 can run a migration stage that fails.
    static func onDisk(
        url: URL,
        schema: Schema,
        plan: any SchemaMigrationPlan.Type,
        protection control: some FileProtectionControl = LiveFileProtection()
    ) throws -> ModelContainer {
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: storeProtection]
        )
        // Paths unencoded: `path()` would turn "Application Support" into "Application%20Support".
        try control.set(storeProtection, atPath: directory.path(percentEncoded: false))

        let configuration = ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(for: schema, migrationPlan: plan, configurations: configuration)
        for suffix in ["", "-wal", "-shm"] {
            let path = url.path(percentEncoded: false) + suffix
            if FileManager.default.fileExists(atPath: path) {
                try control.set(storeProtection, atPath: path)
            }
        }
        return container
    }

    /// A store that lives only in memory: previews and tests.
    public static func inMemory() throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, migrationPlan: UsoolMigrationPlan.self, configurations: configuration)
    }

    /// The fallback after a failed open: empty and in memory, so nothing reaches disk. It can't also refuse saves:
    /// SwiftData backs an in-memory store with `/dev/null`, and `allowsSave: false` makes that store fail to load
    /// (checked by DB-3 on iOS 26.5). `StoreMode.readOnly` is what tells the app to offer no saving.
    static func fallback(schema: Schema) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
