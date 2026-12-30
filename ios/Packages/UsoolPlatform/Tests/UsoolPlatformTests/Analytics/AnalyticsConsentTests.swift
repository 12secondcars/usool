import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G2-24 SP-3 nothing is queued or sent before opt-in, and nothing after opt-out")
@MainActor
struct AnalyticsConsentTests {
    @Test("SP-3: a fresh client is opted out and sends zero requests however many events and flushes")
    func nothingBeforeOptIn() async {
        let rig = AnalyticsRig()
        #expect(rig.client.consent == .optedOut)
        for event in AnalyticsSamples.all + AnalyticsSamples.all { rig.client.track(event) }
        #expect(rig.client.queuedEventCount == 0, "dropped, not kept")
        await rig.client.flush()
        await rig.client.flush()
        #expect(await rig.sender.requests.isEmpty)
        #expect(rig.client.currentAnonymousID == nil, "no id exists before opt-in")
    }

    @Test("SP-3: events tracked before opt-in are not sent when the user opts in later")
    func earlyEventsAreGone() async {
        let rig = AnalyticsRig()
        for event in AnalyticsSamples.all { rig.client.track(event) }
        rig.client.setConsent(.optedIn)
        await rig.client.flush()
        #expect(await rig.sender.requests.isEmpty)
    }

    @Test("SP-3: after opt-out the queue is gone and nothing queued is ever sent")
    func nothingAfterOptOut() async {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for event in AnalyticsSamples.all.prefix(5) { rig.client.track(event) }
        #expect(rig.client.queuedEventCount == 5)
        rig.client.setConsent(.optedOut)
        #expect(rig.client.queuedEventCount == 0)
        #expect(rig.client.currentAnonymousID == nil, "opting out deletes the id")
        await rig.client.flush()
        for event in AnalyticsSamples.all { rig.client.track(event) }
        await rig.client.flush()
        #expect(await rig.sender.requests.isEmpty)
    }

    @Test("SP-3: opting out and back in does not bring the old queue back, and the id is new")
    func optOutThenIn() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        let first = try #require(rig.client.currentAnonymousID)
        rig.client.track(.appOpened(isFirstOpen: true))
        rig.client.setConsent(.optedOut)
        rig.client.setConsent(.optedIn)
        await rig.client.flush()
        #expect(await rig.sender.requests.isEmpty)
        let second = try #require(rig.client.currentAnonymousID)
        #expect(first != second)
    }

    @Test("SP-3: an opt-out between a full batch's trigger and the send still sends nothing")
    func optOutBeforeAutomaticFlushRuns() async {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for _ in 0..<20 { rig.client.track(.dhikrCompleted(.salawat)) }
        rig.client.setConsent(.optedOut)
        for _ in 0..<50 { await Task.yield() }
        #expect(await rig.sender.requests.isEmpty)
    }

    @Test("Opting in twice keeps the same id")
    func optInTwice() throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        let first = try #require(rig.client.currentAnonymousID)
        rig.client.setConsent(.optedIn)
        #expect(rig.client.currentAnonymousID == first)
    }

    @Test("No key, no traffic: a blank or missing project token gives no configuration")
    func noKeyNoConfiguration() {
        #expect(AnalyticsConfiguration(projectToken: nil, region: .europe) == nil)
        #expect(AnalyticsConfiguration(projectToken: "", region: .europe) == nil)
        #expect(AnalyticsConfiguration(projectToken: "  \n", region: .unitedStates) == nil)
        #expect(AnalyticsConfiguration(projectToken: "test-token", region: .unitedStates) != nil)
    }

    @Test("No key, no traffic: without a configuration the factory gives a client that never sends")
    func noKeyFactory() async {
        let sender = RecordingRequestSender()
        let client = AnalyticsClients.make(configuration: nil, sender: sender, appVersion: "1.0.0")
        #expect(client is NoOpAnalyticsClient)
        client.setConsent(.optedIn)
        #expect(client.consent == .optedIn, "the setting still reads back")
        for _ in 0..<3 { for event in AnalyticsSamples.all { client.track(event) } }
        await client.flush()
        #expect(await sender.requests.isEmpty)
    }

    @Test("With a configuration the factory gives the real client")
    func keyFactory() throws {
        let configuration = try #require(AnalyticsConfiguration(projectToken: "test-token", region: .europe))
        let client = AnalyticsClients.make(
            configuration: configuration, sender: RecordingRequestSender(), appVersion: "1.0.0"
        )
        #expect(client is PostHogAnalyticsClient)
        #expect(client.consent == .optedOut)
    }

    @Test("The recording client for feature tests keeps events only while opted in")
    func recordingClient() {
        let client = RecordingAnalyticsClient()
        client.track(.appOpened(isFirstOpen: true))
        #expect(client.tracked.isEmpty)
        client.setConsent(.optedIn)
        client.track(.appOpened(isFirstOpen: true))
        #expect(client.tracked == [.appOpened(isFirstOpen: true)])
        client.resetAnonymousID()
        #expect(client.resetCount == 1)
        #expect(client.tracked.isEmpty)
        client.setConsent(.optedOut)
        #expect(client.consent == .optedOut)
    }

    @Test("The recording client rejects what the real client drops: an out-of-range event is listed, not kept")
    func recordingClientRejects() {
        let client = RecordingAnalyticsClient()
        client.setConsent(.optedIn)
        client.track(.tourStepViewed(step: 0, profile: .new))
        client.track(.tourStepViewed(step: 3, profile: .new))
        #expect(client.tracked == [.tourStepViewed(step: 3, profile: .new)])
        #expect(client.rejected == [.tourStepViewed(step: 0, profile: .new)])
        client.setConsent(.optedOut)
        client.track(.tourStepViewed(step: 0, profile: .new))
        #expect(client.rejected.isEmpty, "opting out clears the list, and an event dropped for consent is not listed")
    }
}
