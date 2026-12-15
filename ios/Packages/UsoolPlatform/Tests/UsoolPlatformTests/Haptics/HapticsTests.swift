import SwiftUI
import Testing
@testable import UsoolPlatform

@Suite("G2-23 Haptics")
@MainActor
struct HapticsTests {
    @Test("03 §6 allows exactly two haptic moments")
    func exactlyTwoMoments() {
        #expect(Set(HapticMoment.allCases) == [.qiblahAligned, .dhikrTap])
        #expect(HapticMoment.allCases.count == 2)
    }

    @Test("The live mapping matches 03 §6: success on alignment, increase on each dhikr tap")
    func mappingMatchesDesign() {
        #expect(HapticMoment.qiblahAligned.feedback == .success)
        #expect(HapticMoment.dhikrTap.feedback == .increase)
    }

    @Test("Live haptics record the moment and count every play, so one root trigger can fire it")
    func liveCounts() {
        let haptics = LiveHaptics()
        #expect(haptics.lastMoment == nil)
        #expect(haptics.playCount == 0)
        haptics.play(.dhikrTap)
        haptics.play(.dhikrTap)
        #expect(haptics.lastMoment == .dhikrTap)
        #expect(haptics.playCount == 2)
        haptics.play(.qiblahAligned)
        #expect(haptics.lastMoment == .qiblahAligned)
        #expect(haptics.playCount == 3)
    }

    @Test("The recording mock keeps every moment in order")
    func recordingMock() {
        let haptics = RecordingHaptics()
        haptics.play(.qiblahAligned)
        haptics.play(.dhikrTap)
        #expect(haptics.played == [.qiblahAligned, .dhikrTap])
    }
}
