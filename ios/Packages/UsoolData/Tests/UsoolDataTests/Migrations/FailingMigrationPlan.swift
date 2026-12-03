import Foundation
import SwiftData
@testable import UsoolData

/// A test-only V2 whose one migration stage throws, so DB-3 can prove a failed migration keeps the V1 store.
/// It reuses the V1 models and adds one, so its checksum differs from V1's.
enum FailingSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] {
        UsoolSchemaV1.models + [Marker.self]
    }

    @Model
    final class Marker {
        var note: String

        init(note: String) {
            self.note = note
        }
    }
}

enum FailingMigrationPlan: SchemaMigrationPlan {
    struct StageFailure: Error {}

    /// Counts the stage's runs, so DB-3 knows the failure came from the stage and not from somewhere earlier.
    final class Runs: @unchecked Sendable {
        private let lock = NSLock()
        private var count = 0
        func add() { lock.withLock { count += 1 } }
        var total: Int { lock.withLock { count } }
    }

    static let runs = Runs()

    static var schemas: [any VersionedSchema.Type] {
        [UsoolSchemaV1.self, FailingSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [
            .custom(
                fromVersion: UsoolSchemaV1.self,
                toVersion: FailingSchemaV2.self,
                willMigrate: { _ in
                    runs.add()
                    throw StageFailure()
                },
                didMigrate: nil
            ),
        ]
    }
}
