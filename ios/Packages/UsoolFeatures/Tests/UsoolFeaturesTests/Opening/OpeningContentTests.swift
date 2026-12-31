import Testing
@testable import UsoolFeatures

// G3-02: every word on the Opening comes from the app catalog's `opening.*` keys (docs/09 §7.1).

@Suite("OpeningContent")
struct OpeningContentTests {
    @Test func everyStringResolvesFromTheCatalog() throws {
        let copy = try CatalogFixture.copy()
        let content = OpeningContent(copy: copy)
        let pairs: [(String, String)] = [
            (content.bismillah, "opening.bismillah"), (content.dedication, "opening.dedication"),
            (content.sadaqahJariyah, "opening.sadaqahJariyah"), (content.loadingLabel, "opening.loadingLabel"),
            (content.begin, "opening.begin"), (content.firstTime, "opening.firstTime"),
            (content.tryAgain, "error.startupFailed.action"),
        ]
        for (value, key) in pairs {
            #expect(value == CatalogFixture.value(of: key), "\(key)")
        }
    }

    /// The wordmark is the app's name, not language, so it has no key.
    @Test func theWordmarkIsTheAppName() throws {
        #expect(OpeningContent(copy: try CatalogFixture.copy()).wordmark == "Usool")
    }
}
