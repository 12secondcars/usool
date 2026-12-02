import SwiftData

/// Every released schema in order, and the stages between them. V1 only for now.
public enum UsoolMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [UsoolSchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}
