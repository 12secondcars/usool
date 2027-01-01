import Foundation
import Testing
@testable import UsoolFeatures

// G3-21, PRD §4.2, E2E-8: usool:// and usool.app links become typed routes; only lessons and words the pack has open,
// and a partner link carries a slug and nothing else.
@Suite("Deep links")
struct DeepLinkTests {
    private func link(_ text: String) throws -> DeepLink? {
        let store = try PackFixture.store()
        return DeepLink(url: try #require(URL(string: text)), content: store)
    }

    @Test("A lesson link, by scheme or by the web address")
    func lesson() throws {
        #expect(try link("usool://lesson/3.3") == .route(.lesson(id: "3.3")))
        #expect(try link("https://usool.app/l/3.3") == .route(.lesson(id: "3.3")))
        #expect(try link("https://www.usool.app/l/1.1/") == .route(.lesson(id: "1.1")))
    }

    @Test("A word link lands on the word in its set")
    func word() throws {
        #expect(try link("usool://words/islam/wudu") == .route(.word(setId: "islam", wordId: "wudu")))
    }

    @Test("A partner link sets the partner by its slug")
    func partner() throws {
        #expect(try link("https://usool.app/p/masjid-al-noor") == .partner(slug: "masjid-al-noor"))
    }

    @Test("Anything the app does not have, or another site, opens nothing", arguments: [
        "usool://lesson/9.9", "usool://words/iman/wudu", "usool://words/islam/nothing", "usool://settings",
        "https://example.com/l/3.3", "https://usool.app/x/3.3", "https://usool.app/p/Not%20A%20Slug",
        "https://usool.app/p/", "usool://lesson", "http://usool.app/l/3.3",
    ])
    func unknown(text: String) throws {
        #expect(try link(text) == nil)
    }
}
