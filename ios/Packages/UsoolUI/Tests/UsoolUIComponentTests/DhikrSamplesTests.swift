import Testing
@testable import UsoolUI

/// The remembrance copy in previews and snapshots is approved text. It is generated from the app's String Catalog
/// (Scripts/generate-dhikr-samples.py), never typed; these tests compare it, scalar for scalar, with the catalog.
@MainActor
@Suite("DhikrSamples")
struct DhikrSamplesTests {
    private func scalars(_ text: String) -> [UInt32] { text.unicodeScalars.map(\.value) }

    @Test func theKickerAndLineAreByteIdenticalToTheApprovedStrings() throws {
        let catalog = try CatalogReader.strings(at: CatalogReader.app)
        let kicker = try #require(CatalogReader.value(for: "today.dhikrKicker", in: catalog))
        let line = try #require(CatalogReader.value(for: "today.dhikrSalawat", in: catalog))
        #expect(scalars(DhikrCounter.sampleKicker) == scalars(kicker))
        #expect(scalars(DhikrCounter.sampleLine) == scalars(line))
        // The honorific after "the Prophet" is the single character U+FDFA.
        #expect(DhikrCounter.sampleLine.unicodeScalars.contains { $0.value == 0xFDFA })
    }

    @Test func theLabelIsTheApprovedSentenceWithoutItsCount() throws {
        let approved = try #require(
            CatalogReader.value(for: "today.dhikrA11y", in: CatalogReader.strings(at: CatalogReader.app))
        )
        #expect(approved == "\(DhikrCounter.sampleLabel). {count} of 10.")
    }
}
