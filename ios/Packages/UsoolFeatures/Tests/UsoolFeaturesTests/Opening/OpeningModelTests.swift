import Testing
import UsoolDomain
@testable import UsoolFeatures

// G3-02, PRD §6.0, QA OP-2: advance at max(2.0 s, data ready), capped at 3.0 s for the network part; a tap counts
// from 0.5 s. The model is fed elapsed times, so no test sleeps.

@MainActor
@Suite("OpeningModel")
struct OpeningModelTests {
    @Test func waitsTwoSecondsWhenTheDataIsReadyEarly() {
        let model = OpeningModel()
        model.ready(at: .milliseconds(300), firstLaunch: false)
        model.tick(.milliseconds(1999))
        #expect(model.result == nil)
        model.tick(.seconds(2))
        #expect(model.result == .init(firstLaunch: false))
    }

    @Test func routesAsSoonAsDataArrivesAfterTwoSeconds() {
        let model = OpeningModel()
        model.tick(.seconds(2))
        #expect(model.result == nil)
        model.ready(at: .milliseconds(2400), firstLaunch: true)
        #expect(model.result == .init(firstLaunch: true))
    }

    @Test func theNextCheckIsTheRouteTime() {
        let model = OpeningModel()
        #expect(model.nextCheck == Opening.hardCap)
        model.ready(at: .milliseconds(700), firstLaunch: false)
        #expect(model.nextCheck == Opening.minimumDisplay)
    }

    @Test func aTapBeforeHalfASecondDoesNothing() {
        let model = OpeningModel()
        model.ready(at: .milliseconds(100), firstLaunch: false)
        model.tap(at: .milliseconds(499))
        #expect(model.result == nil)
        model.tap(at: .milliseconds(500))
        #expect(model.result == .init(firstLaunch: false))
    }

    /// A tap before the profile is read cannot know where to go; it goes as soon as the profile is read.
    @Test func aTapBeforeTheDataIsReadyRoutesWhenItArrives() {
        let model = OpeningModel()
        model.tap(at: .milliseconds(800))
        #expect(model.result == nil)
        model.ready(at: .milliseconds(900), firstLaunch: true)
        #expect(model.result == .init(firstLaunch: true))
    }

    @Test func routesOnlyOnce() {
        let model = OpeningModel()
        model.ready(at: .milliseconds(100), firstLaunch: true)
        model.tick(.seconds(2))
        let first = model.result
        model.tap(at: .seconds(3))
        model.tick(.seconds(3))
        #expect(model.result == first)
        #expect(model.routeCount == 1)
    }

    /// The Welcome link shows on a first launch only, so only once the profile has been read.
    @Test func theWelcomeLinkWaitsForTheProfile() {
        let first = OpeningModel()
        #expect(!first.showsWelcomeLink)
        first.ready(at: .zero, firstLaunch: true)
        #expect(first.showsWelcomeLink)
        let later = OpeningModel()
        later.ready(at: .zero, firstLaunch: false)
        #expect(!later.showsWelcomeLink)
    }

    /// `-usool-opening-hold` (UI tests only): the Opening waits for a tap, so a test can read it.
    @Test func aHeldOpeningWaitsForATap() {
        let model = OpeningModel(autoAdvance: false)
        model.ready(at: .milliseconds(100), firstLaunch: false)
        model.tick(.seconds(3))
        #expect(model.result == nil)
        model.tap(at: .seconds(4))
        #expect(model.result == .init(firstLaunch: false))
    }

    @Test func aFailedStartupIsKeptAndNeverRoutes() {
        let model = OpeningModel()
        model.failed()
        model.tick(.seconds(3))
        model.tap(at: .seconds(3))
        #expect(model.result == nil)
        #expect(model.didFail)
    }

    // H-43 (a), 31 Dec 2026: a failed startup offers Try again instead of begin.

    @Test func aFailedStartupShowsTryAgainAndHidesTheWelcomeLink() {
        let model = OpeningModel()
        #expect(!model.showsRetry)
        model.failed()
        #expect(model.showsRetry)
        #expect(!model.showsWelcomeLink)
    }

    @Test func tryAgainGoesBackToLoadingAndRoutesWhenTheRetrySucceeds() {
        let model = OpeningModel()
        model.failed()
        model.retry()
        #expect(!model.showsRetry)
        #expect(!model.didFail)
        model.tick(.seconds(4))
        #expect(model.result == nil, "no route until the retry has read the profile")
        model.ready(at: .seconds(5), firstLaunch: true)
        #expect(model.result == .init(firstLaunch: true), "past 2.0 s, a successful retry routes at once")
    }

    @Test func aRetryThatFailsAgainShowsTryAgainAgain() {
        let model = OpeningModel()
        model.failed()
        model.retry()
        model.failed()
        #expect(model.showsRetry)
        #expect(model.result == nil)
    }
}
