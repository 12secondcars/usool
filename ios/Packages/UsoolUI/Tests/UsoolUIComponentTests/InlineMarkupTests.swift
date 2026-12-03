import Testing
@testable import UsoolUI

@Suite("InlineMarkup")
struct InlineMarkupTests {
    @Test func plainTextIsOneRun() {
        #expect(InlineMarkup.runs("No markup here.") == [.init(text: "No markup here.")])
    }

    @Test func boldAndItalicBecomeRuns() {
        let runs = InlineMarkup.runs("Washing **means** pouring, *wiping* does not.")
        #expect(runs == [
            .init(text: "Washing "),
            .init(text: "means", isBold: true),
            .init(text: " pouring, "),
            .init(text: "wiping", isItalic: true),
            .init(text: " does not."),
        ])
    }

    @Test func markersAreRemovedFromThePlainText() {
        #expect(InlineMarkup.plain("Filth does **not** break wudu.") == "Filth does not break wudu.")
    }

    @Test func aMarkerWithoutAPartnerStaysAsTyped() {
        #expect(InlineMarkup.plain("5 * 3 = 15") == "5 * 3 = 15")
        #expect(InlineMarkup.plain("a **b") == "a **b")
    }

    @Test func theTextBetweenMarkersIsNeverChanged() {
        let source = "Say **\(PreviewSamples.takbir)** now"
        #expect(InlineMarkup.plain(source) == "Say \(PreviewSamples.takbir) now")
    }
}
