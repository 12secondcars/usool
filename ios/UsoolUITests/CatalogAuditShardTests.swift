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

    func testEveryShardHasAClassForEverySize() {
        let classes: [[CatalogAuditTests.Type]] = [
            [CatalogAuditStandardShard1Tests.self, CatalogAuditStandardShard12Tests.self],
            [CatalogAuditAX3Shard1Tests.self, CatalogAuditAX3Shard12Tests.self],
            [CatalogAuditAX5Shard1Tests.self, CatalogAuditAX5Shard12Tests.self],
        ]
        for (index, size) in CatalogAuditTextSize.allCases.enumerated() {
            XCTAssertEqual(classes[index][0].size, size)
            XCTAssertEqual(classes[index][0].shard, 0)
            XCTAssertEqual(classes[index][1].shard, CatalogAuditShards.shards.count - 1)
            XCTAssertEqual(classes[index][1].pages, CatalogAuditShards.shards.last)
        }
        XCTAssertEqual(CatalogAuditShards.shards.count, 12, "add a class per size for a new shard")
    }
}
