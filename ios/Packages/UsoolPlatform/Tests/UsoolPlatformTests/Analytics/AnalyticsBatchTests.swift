import Foundation
import Testing
@testable import UsoolPlatform

@Suite("G2-24 analytics batches, ids and reset")
@MainActor
struct AnalyticsBatchTests {
    @Test("The request is a POST of JSON to the region's /batch/ with the token in the body only")
    func requestShape() async throws {
        let rig = AnalyticsRig(token: "test-token")
        rig.client.setConsent(.optedIn)
        rig.client.track(.qiblahAligned(source: .manual))
        await rig.client.flush()
        let request = try #require(await rig.sender.requests.first)
        #expect(request.url == URL(string: "https://eu.i.posthog.com/batch/"))
        #expect(request.url.absoluteString.contains("test-token") == false)
        let batch = try DecodedBatch(request.body)
        #expect(batch.apiKey == "test-token")
        #expect(batch.topLevelKeys == ["api_key", "historical_migration", "batch"])
        let american = AnalyticsConfiguration(projectToken: "t", region: .unitedStates)
        #expect(american?.batchURL == URL(string: "https://us.i.posthog.com/batch/"))
    }

    @Test("Every event carries the one random anonymous id, and nothing person-shaped")
    func oneRandomID() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        rig.client.track(.appOpened(isFirstOpen: true))
        rig.client.track(.openingShown(durationMilliseconds: 900))
        await rig.client.flush()
        let events = try await rig.sentEvents()
        #expect(events.map(\.distinctID) == ["id-1", "id-1"])
    }

    @Test("The default id is a random UUID, different for every client")
    func defaultIDIsRandom() throws {
        let configuration = try #require(AnalyticsConfiguration(projectToken: "test-token", region: .europe))
        let ids = (0..<2).map { _ -> String in
            let client = PostHogAnalyticsClient(
                configuration: configuration, sender: RecordingRequestSender(), appVersion: "1"
            )
            client.setConsent(.optedIn)
            return client.currentAnonymousID ?? ""
        }
        #expect(ids.allSatisfy { UUID(uuidString: $0) != nil })
        #expect(ids[0] != ids[1])
    }

    @Test("Reset rotates the id, empties the queue and keeps consent (DB-5, H-32)")
    func resetRotates() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        rig.client.track(.appOpened(isFirstOpen: true))
        await rig.client.flush()
        rig.client.track(.openingShown(durationMilliseconds: 500))
        rig.client.resetAnonymousID()
        #expect(rig.client.consent == .optedIn)
        #expect(rig.client.queuedEventCount == 0)
        #expect(rig.client.currentAnonymousID == "id-2")
        rig.client.track(.guideCompleted(.wudu))
        await rig.client.flush()
        let events = try await rig.sentEvents()
        #expect(events.map(\.name) == ["app_opened", "guide_completed"], "the queued event before reset was dropped")
        #expect(events.map(\.distinctID) == ["id-1", "id-2"])
    }

    @Test("Reset while opted out creates nothing")
    func resetWhileOptedOut() {
        let rig = AnalyticsRig()
        rig.client.resetAnonymousID()
        #expect(rig.client.currentAnonymousID == nil)
        #expect(rig.client.consent == .optedOut)
    }

    @Test("A full batch of 20 goes by itself; fewer wait for flush")
    func batchesAtTwenty() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for _ in 0..<19 { rig.client.track(.dhikrCompleted(.salawat)) }
        for _ in 0..<50 { await Task.yield() }
        #expect(await rig.sender.requests.isEmpty)
        rig.client.track(.dhikrCompleted(.salawat))
        var sent = 0
        for _ in 0..<500 where sent == 0 {
            await Task.yield()
            sent = await rig.sender.requests.count
        }
        #expect(sent == 1)
        #expect(try await rig.sentEvents().count == 20)
    }

    @Test("The queue holds at most 100 events, dropping the oldest, and goes in batches of at most 20")
    func queueCap() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        for step in 1...150 { rig.client.track(.tourStepViewed(step: step % 8 + 1, profile: .new)) }
        #expect(rig.client.queuedEventCount == 100)
        await rig.client.flush()
        let requests = await rig.sender.requests
        #expect(try await rig.sentEvents().count == 100)
        #expect(try requests.allSatisfy { try DecodedBatch($0.body).events.count <= 20 })
        #expect(rig.client.queuedEventCount == 0)
    }

    @Test("The timestamp is the moment of the event, in ISO 8601 UTC")
    func timestamp() async throws {
        let rig = AnalyticsRig()
        rig.client.setConsent(.optedIn)
        rig.client.track(.appOpened(isFirstOpen: false))
        await rig.client.flush()
        let event = try #require(try await rig.sentEvents().first)
        #expect(event.timestamp == "2026-11-30T00:53:20.000Z")
    }

    @Test("A request that fails is dropped: nothing is kept, retried or written to disk")
    func failureDrops() async {
        let sender = RecordingRequestSender(failing: true)
        let configuration = AnalyticsConfiguration(projectToken: "test-token", region: .europe)!
        let client = PostHogAnalyticsClient(configuration: configuration, sender: sender, appVersion: "1")
        client.setConsent(.optedIn)
        client.track(.appOpened(isFirstOpen: true))
        await client.flush()
        #expect(client.queuedEventCount == 0)
        await client.flush()
        #expect(await sender.attempts == 1)
    }

    @Test("A failed send drops the rest of that flush, not only the failing batch")
    func failureDropsRestOfFlush() async {
        let sender = RecordingRequestSender(failing: true)
        let configuration = AnalyticsConfiguration(projectToken: "test-token", region: .europe)!
        let client = PostHogAnalyticsClient(configuration: configuration, sender: sender, appVersion: "1")
        client.setConsent(.optedIn)
        for _ in 0..<19 { client.track(.dhikrCompleted(.salawat)) }
        client.track(.dhikrCompleted(.salawat))
        client.track(.dhikrCompleted(.salawat))
        await client.flush()
        #expect(await sender.attempts == 1, "the second batch is not tried")
        #expect(client.queuedEventCount == 0)
    }

    private func gatedClient() -> (PostHogAnalyticsClient, GatedRequestSender) {
        let sender = GatedRequestSender()
        let configuration = AnalyticsConfiguration(projectToken: "test-token", region: .europe)!
        let client = PostHogAnalyticsClient(configuration: configuration, sender: sender, appVersion: "1")
        client.setConsent(.optedIn)
        for _ in 0..<40 { client.track(.dhikrCompleted(.salawat)) }
        return (client, sender)
    }

    private func waitUntilSuspended(_ sender: GatedRequestSender) async {
        for _ in 0..<2_000 where await !sender.isSuspended { await Task.yield() }
    }

    private func settle() async {
        for _ in 0..<300 { await Task.yield() }
    }

    @Test("Opting out during a multi-batch flush: the request already handed over is the last one")
    func optOutDuringFlush() async {
        let (client, sender) = gatedClient()
        let flushing = Task { await client.flush() }
        await waitUntilSuspended(sender)
        #expect(await sender.attempts == 1)
        client.setConsent(.optedOut)
        await sender.resume()
        await flushing.value
        await settle()
        #expect(await sender.attempts == 1, "no second batch after opt-out")
        #expect(await sender.requests.count == 1)
        #expect(client.queuedEventCount == 0)
    }

    @Test("Resetting the id during a multi-batch flush: nothing more of the old queue is sent")
    func resetDuringFlush() async {
        let (client, sender) = gatedClient()
        let flushing = Task { await client.flush() }
        await waitUntilSuspended(sender)
        #expect(await sender.attempts == 1)
        client.resetAnonymousID()
        await sender.resume()
        await flushing.value
        await settle()
        #expect(await sender.attempts == 1, "no second batch under the old id after reset")
        #expect(client.queuedEventCount == 0)
    }

    @Test("A version that does not match the pattern is replaced, even when it is all digits")
    func versionPattern() async throws {
        let legal = ["1.0.0", "12.34.56.78", "7"]
        for version in legal + ["1234567890", "12345.1", "1.2.3.4.5", "1..2", ".1", "1."] {
            let rig = AnalyticsRig(appVersion: version)
            rig.client.setConsent(.optedIn)
            rig.client.track(.appOpened(isFirstOpen: true))
            await rig.client.flush()
            let event = try #require(try await rig.sentEvents().first)
            let shipped = event.properties["app_version"] as? String
            #expect(shipped == (legal.contains(version) ? version : "unknown"), "version \(version)")
        }
    }
}
