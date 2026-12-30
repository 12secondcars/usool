import XCTest

/// The audit's test classes: one for each shard of pages (`CatalogAuditShards`) and text size. Each inherits the one
/// audit test from `CatalogAuditTests`, so parallel workers can take a class each. A new shard needs a class here
/// for every size; `CatalogAuditShardTests` fails when one is missing.

class CatalogAuditStandardShard1Tests: CatalogAuditTests {
    override class var shard: Int { 0 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard2Tests: CatalogAuditTests {
    override class var shard: Int { 1 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard3Tests: CatalogAuditTests {
    override class var shard: Int { 2 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard4Tests: CatalogAuditTests {
    override class var shard: Int { 3 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard5Tests: CatalogAuditTests {
    override class var shard: Int { 4 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard6Tests: CatalogAuditTests {
    override class var shard: Int { 5 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard7Tests: CatalogAuditTests {
    override class var shard: Int { 6 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard8Tests: CatalogAuditTests {
    override class var shard: Int { 7 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard9Tests: CatalogAuditTests {
    override class var shard: Int { 8 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard10Tests: CatalogAuditTests {
    override class var shard: Int { 9 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard11Tests: CatalogAuditTests {
    override class var shard: Int { 10 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditStandardShard12Tests: CatalogAuditTests {
    override class var shard: Int { 11 }
    override class var size: CatalogAuditTextSize { .standard }
}

class CatalogAuditAX3Shard1Tests: CatalogAuditTests {
    override class var shard: Int { 0 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard2Tests: CatalogAuditTests {
    override class var shard: Int { 1 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard3Tests: CatalogAuditTests {
    override class var shard: Int { 2 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard4Tests: CatalogAuditTests {
    override class var shard: Int { 3 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard5Tests: CatalogAuditTests {
    override class var shard: Int { 4 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard6Tests: CatalogAuditTests {
    override class var shard: Int { 5 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard7Tests: CatalogAuditTests {
    override class var shard: Int { 6 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard8Tests: CatalogAuditTests {
    override class var shard: Int { 7 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard9Tests: CatalogAuditTests {
    override class var shard: Int { 8 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard10Tests: CatalogAuditTests {
    override class var shard: Int { 9 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard11Tests: CatalogAuditTests {
    override class var shard: Int { 10 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX3Shard12Tests: CatalogAuditTests {
    override class var shard: Int { 11 }
    override class var size: CatalogAuditTextSize { .accessibility3 }
}

class CatalogAuditAX5Shard1Tests: CatalogAuditTests {
    override class var shard: Int { 0 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard2Tests: CatalogAuditTests {
    override class var shard: Int { 1 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard3Tests: CatalogAuditTests {
    override class var shard: Int { 2 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard4Tests: CatalogAuditTests {
    override class var shard: Int { 3 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard5Tests: CatalogAuditTests {
    override class var shard: Int { 4 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard6Tests: CatalogAuditTests {
    override class var shard: Int { 5 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard7Tests: CatalogAuditTests {
    override class var shard: Int { 6 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard8Tests: CatalogAuditTests {
    override class var shard: Int { 7 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard9Tests: CatalogAuditTests {
    override class var shard: Int { 8 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard10Tests: CatalogAuditTests {
    override class var shard: Int { 9 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard11Tests: CatalogAuditTests {
    override class var shard: Int { 10 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}

class CatalogAuditAX5Shard12Tests: CatalogAuditTests {
    override class var shard: Int { 11 }
    override class var size: CatalogAuditTextSize { .accessibility5 }
}
