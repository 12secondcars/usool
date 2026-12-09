import Foundation
import Testing
@testable import UsoolContent

/// G0-11: an unknown block type fails loudly in debug builds and tests, and in release builds is left out
/// with a report (the app turns it into a Sentry breadcrumb). It is never dropped silently.
struct UnknownBlockTests {
    /// A lesson whose second block has a type this app version doesn't know.
    private static let lesson = Data("""
    {
      "id": "2.1", "stageId": "2", "order": 1, "slug": "a-lesson", "title": "A lesson", "minutes": 6,
      "essential": true, "template": "article", "followsSchool": "all", "contentVersion": "0.1.0",
      "review": {
        "lessonId": "2.1", "status": "pending", "sources": [], "reviewedBy": [],
        "contentHash": "sha256:0000000000000000000000000000000000000000000000000000000000000000"
      },
      "blocks": [
        {"type": "imams", "id": "b1"},
        {"type": "video", "id": "b2", "src": "clip"},
        {"type": "nisab", "id": "b3"}
      ]
    }
    """.utf8)

    /// Collects reports from the `@Sendable` reporter.
    private final class Reports: @unchecked Sendable {
        private let lock = NSLock()
        private var items: [UnknownBlock] = []
        func add(_ block: UnknownBlock) { lock.withLock { items.append(block) } }
        var all: [UnknownBlock] { lock.withLock { items } }
    }

    @Test("Without options, an unknown block type throws and names the type, id and place")
    func failsByDefault() {
        #expect {
            _ = try ContentJSON.decoder().decode(Lesson.self, from: Self.lesson)
        } throws: { error in
            guard case let ContentDecodingError.unknownBlockType(block) = error else { return false }
            return block == UnknownBlock(type: "video", id: "b2", path: "blocks[1]")
        }
    }

    @Test("The fail policy throws with a clear message")
    func failPolicyThrows() throws {
        let decoder = ContentJSON.decoder(options: ContentDecodingOptions(unknownBlocks: .fail))
        do {
            _ = try decoder.decode(Lesson.self, from: Self.lesson)
            Issue.record("an unknown block type decoded")
        } catch {
            #expect(ContentJSON.describe(error) == "blocks[1]: unknown block type \"video\" (id b2)")
        }
    }

    @Test("The skip policy leaves the block out and reports it exactly once")
    func skipPolicyReports() throws {
        let reports = Reports()
        let options = ContentDecodingOptions(unknownBlocks: .skip { reports.add($0) })
        let lesson = try ContentJSON.decoder(options: options).decode(Lesson.self, from: Self.lesson)

        #expect(lesson.blocks.map(\.id) == ["b1", "b3"])
        #expect(reports.all == [UnknownBlock(type: "video", id: "b2", path: "blocks[1]")])
    }

    @Test("A block decoded on its own can't be skipped, so it throws under either policy")
    func standaloneBlockThrows() {
        let block = Data(#"{"type": "video", "id": "b9"}"#.utf8)
        let options = ContentDecodingOptions(unknownBlocks: .skip { _ in })
        #expect(throws: ContentDecodingError.self) {
            _ = try ContentJSON.decoder(options: options).decode(Block.self, from: block)
        }
    }

    @Test("Debug builds and tests fail on unknown blocks; release builds skip and report")
    func standardPolicyFollowsTheBuild() {
        let options = ContentDecodingOptions.standard { _ in }
        #if DEBUG
        #expect(options.unknownBlocks.isFail)
        #else
        #expect(!options.unknownBlocks.isFail)
        #endif
    }
}
