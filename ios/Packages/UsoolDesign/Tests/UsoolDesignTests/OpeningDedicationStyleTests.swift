import SwiftUI
import Testing
@testable import UsoolDesign

/// The Opening dedication's named style (ADR 025 addendum, 17 Dec 2026, H-39 (al)); the frame is
/// `prototype/Splash.dc.html:36`.
@MainActor
@Suite("Opening dedication style")
struct OpeningDedicationStyleTests {
    @Test func itKeepsTheSizeAndWeightTheOpeningHasAlwaysDrawn() {
        #expect(UsoolFont.OpeningDedication.size == 22)
        #expect(UsoolFont.OpeningDedication.weight == .semibold)
        #expect(UsoolFont.OpeningDedication.accentWeight == .extrabold)
        #expect(UsoolFont.OpeningDedication.relativeTo == UsoolFont.Style.titleM.relativeTo)
    }

    @Test func itsLinePitchIsTheFramesThirtyOneAndAHalfPointsNotTheTables() {
        #expect(UsoolFont.OpeningDedication.linePitch == 31.5)  // 21 px at 1.5
        #expect(UsoolFont.OpeningDedication.linePitch != UsoolFont.lineHeightPoints(.titleM))  // 27.5, the table
    }

    @Test func itHasNoLetterTightening() {
        #expect(UsoolFont.OpeningDedication.trackingEm == 0)
        #expect(UsoolFont.Style.titleM.trackingEm < 0)  // control: the style it does not take is tight
    }

    @Test func itsModifierCarriesThePitchAndTheTableModifierCarriesTheTables() {
        let pitch = { (view: Any) in Mirror(reflecting: view).descendant("modifier", "base") as? CGFloat }
        let dedication = Color.clear.usoolOpeningDedicationLineHeight()
        let table = Color.clear.usoolLineHeight(.titleM)
        #expect(pitch(dedication) == 31.5)
        #expect(pitch(table) == 27.5)  // control: the reader sees the other one too
        #expect(pitch(Color.clear) == nil)
    }
}
