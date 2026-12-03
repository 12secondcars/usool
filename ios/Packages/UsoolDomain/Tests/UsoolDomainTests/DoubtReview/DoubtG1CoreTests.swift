import Testing
@testable import UsoolDomain

/// Red tests from the G1-10 to G1-14 doubt review. Each one is a defect for the owner to fix; never skip or loosen it.
@Suite("Doubt review G1 core")
struct DoubtG1CoreTests {
    /// QA QB-13 says the UI says "You're at the Kaʿbah" at the Kaʿbah, with no condition on the compass.
    /// `Qiblah.instruction(from:heading:)` checks the heading first, so with no heading yet (compass off, still
    /// starting, or not supported) someone standing at the Kaʿbah gets nil instead of the at-the-Kaʿbah state.
    @Test("QB-13 doubt: at the Kaʿbah the state does not wait for a compass heading")
    func atKaabahWithoutHeading() throws {
        let kaabah = try #require(Qiblah.Coordinate(latitude: 21.4225, longitude: 39.8262))
        #expect(Qiblah.instruction(from: kaabah, heading: .nan) == .atKaabah)
    }
}
