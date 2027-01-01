import Testing
@testable import UsoolDomain

// PRD §6.17: Settings' ʿAsr time follows the school unless the user overrides it (09 §7.9: Follows your school /
// Standard / Hanafi). Prayer times read a school only for ʿAsr, so the override is a school for prayer times.
@Suite("ʿAsr time")
struct AsrTimeTests {
    @Test("Following the school keeps it", arguments: SchoolOfLaw.allCases)
    func follows(_ school: SchoolOfLaw) {
        #expect(AsrTime.followsSchool.prayerSchool(for: school) == school)
    }

    @Test("Hanafi gives the Hanafi ʿAsr for every school", arguments: SchoolOfLaw.allCases)
    func hanafi(_ school: SchoolOfLaw) {
        #expect(AsrTime.hanafi.prayerSchool(for: school).asrMethod == .hanafi)
    }

    @Test("Standard gives the standard ʿAsr and keeps a non-Hanafi school", arguments: SchoolOfLaw.allCases)
    func standard(_ school: SchoolOfLaw) {
        let chosen = AsrTime.standard.prayerSchool(for: school)
        #expect(chosen.asrMethod == .standard)
        if school != .hanafi { #expect(chosen == school) }
    }

    @Test("Stored by raw value; anything else follows the school")
    func stored() {
        #expect(AsrTime(stored: "hanafi") == .hanafi)
        #expect(AsrTime(stored: "standard") == .standard)
        #expect(AsrTime(stored: nil) == .followsSchool)
        #expect(AsrTime(stored: "shadow") == .followsSchool)
    }
}
