import Testing
@testable import UsoolFeatures

// G3-20: a tap on a prayer reminder opens Today, even when it arrives before the tabs can show.
@MainActor
@Suite("Notification taps")
struct NotificationTapsTests {
    @Test("A tap goes where the root says; one before that waits for it")
    func routes() {
        let taps = NotificationTaps()
        var opened = 0
        taps.tapped(identifier: "prayer.2026-11-29.asr")
        #expect(opened == 0)
        taps.onTap = { opened += 1 }
        #expect(opened == 1, "The waiting tap is delivered")
        taps.tapped(identifier: "prayer.2026-11-30.fajr")
        #expect(opened == 2)
    }

    @Test("A notification this app did not schedule as a reminder is left alone")
    func others() {
        let taps = NotificationTaps()
        var opened = 0
        taps.onTap = { opened += 1 }
        taps.tapped(identifier: "friday.2026-12-04")
        #expect(opened == 0)
    }
}
