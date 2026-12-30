import XCTest

/// The shard list, checked without a device.
final class CatalogAuditShardTests: XCTestCase {
    func testEveryPageIsInExactlyOneShard() {
        let catalog = CatalogAuditShards.allPages
        XCTAssertEqual(CatalogAuditShards.problems(catalog: catalog, shards: CatalogAuditShards.shards), [])
        XCTAssertEqual(Set(catalog).count, catalog.count, "a page is in two shards")
    }

    func testAPageInNoShardFails() {
        let catalog = CatalogAuditShards.allPages + ["SyntheticNewPage"]
        let problems = CatalogAuditShards.problems(catalog: catalog, shards: CatalogAuditShards.shards)
        XCTAssertEqual(problems.count, 1)
        XCTAssertTrue(problems[0].contains("SyntheticNewPage"))
    }

    func testAPageInTwoShardsFails() {
        let shards = CatalogAuditShards.shards + [[CatalogAuditShards.allPages[0]]]
        let problems = CatalogAuditShards.problems(catalog: CatalogAuditShards.allPages, shards: shards)
        XCTAssertTrue(problems.contains { $0.contains("more than one shard") })
    }

    func testAPageGoneFromTheCatalogFails() {
        let catalog = Array(CatalogAuditShards.allPages.dropFirst())
        let problems = CatalogAuditShards.problems(catalog: catalog, shards: CatalogAuditShards.shards)
        XCTAssertTrue(problems.contains { $0.contains("not in the catalog") })
    }

    func testEveryPageThatCarriesAnApprovalIsInAShard() {
        let all = Set(CatalogAuditShards.allPages)
        XCTAssertFalse(CatalogAuditShards.pagesWithApprovals.isEmpty)
        XCTAssertEqual(CatalogAuditShards.pagesWithApprovals.subtracting(all), [])
    }

    /// Every shard class, listed. The (size, shard) pairs must be sizes x 0..<shards.count, each once: a class that
    /// repeats a pair, or a pair with no class, leaves pages unaudited or audited twice.
    func testEveryShardHasAClassForEverySize() {
        let classes: [CatalogAuditTests.Type] = [
            CatalogAuditStandardShard1Tests.self, CatalogAuditStandardShard2Tests.self,
            CatalogAuditStandardShard3Tests.self, CatalogAuditStandardShard4Tests.self,
            CatalogAuditStandardShard5Tests.self, CatalogAuditStandardShard6Tests.self,
            CatalogAuditStandardShard7Tests.self, CatalogAuditStandardShard8Tests.self,
            CatalogAuditStandardShard9Tests.self, CatalogAuditStandardShard10Tests.self,
            CatalogAuditStandardShard11Tests.self, CatalogAuditStandardShard12Tests.self,
            CatalogAuditAX3Shard1Tests.self, CatalogAuditAX3Shard2Tests.self,
            CatalogAuditAX3Shard3Tests.self, CatalogAuditAX3Shard4Tests.self,
            CatalogAuditAX3Shard5Tests.self, CatalogAuditAX3Shard6Tests.self,
            CatalogAuditAX3Shard7Tests.self, CatalogAuditAX3Shard8Tests.self,
            CatalogAuditAX3Shard9Tests.self, CatalogAuditAX3Shard10Tests.self,
            CatalogAuditAX3Shard11Tests.self, CatalogAuditAX3Shard12Tests.self,
            CatalogAuditAX5Shard1Tests.self, CatalogAuditAX5Shard2Tests.self,
            CatalogAuditAX5Shard3Tests.self, CatalogAuditAX5Shard4Tests.self,
            CatalogAuditAX5Shard5Tests.self, CatalogAuditAX5Shard6Tests.self,
            CatalogAuditAX5Shard7Tests.self, CatalogAuditAX5Shard8Tests.self,
            CatalogAuditAX5Shard9Tests.self, CatalogAuditAX5Shard10Tests.self,
            CatalogAuditAX5Shard11Tests.self, CatalogAuditAX5Shard12Tests.self,
        ]
        struct Pair: Hashable { let size: CatalogAuditTextSize; let shard: Int }
        let shardCount = CatalogAuditShards.shards.count
        XCTAssertEqual(shardCount, 12, "add a class per size for a new shard")
        let pairs = classes.map { Pair(size: $0.size, shard: $0.shard) }
        let expected = Set(CatalogAuditTextSize.allCases.flatMap { size in
            (0..<shardCount).map { Pair(size: size, shard: $0) }
        })
        XCTAssertEqual(classes.count, expected.count, "a (size, shard) pair has two classes or none")
        XCTAssertEqual(Set(pairs), expected)
        for type in classes {
            XCTAssertEqual(type.pages, CatalogAuditShards.shards[type.shard], "\(type) audits the wrong pages")
        }
    }
}
