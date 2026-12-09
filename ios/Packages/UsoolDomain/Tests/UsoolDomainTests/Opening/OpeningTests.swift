import Testing
@testable import UsoolDomain

private let thirtyMinutes = Duration.seconds(30 * 60)

private let launches: [(Opening.Launch, Bool)] = [
    (.cold, true),
    (.resume(afterBackground: .zero), false),
    (.resume(afterBackground: .seconds(5 * 60)), false),
    (.resume(afterBackground: thirtyMinutes - .milliseconds(1)), false),
    (.resume(afterBackground: thirtyMinutes), true),
    (.resume(afterBackground: .seconds(2 * 60 * 60)), true),
]

@Suite("Opening")
struct OpeningTests {
    @Test("OP-1: Opening shows on a cold start, not on a resume under 30 min, again from 30 min", arguments: launches)
    func shouldShow(_ launch: Opening.Launch, _ expected: Bool) {
        #expect(Opening.shouldShow(launch) == expected)
    }

    @Test("OP-1: a negative time in the background (clock changed) shows the Opening")
    func clockChanged() {
        #expect(Opening.shouldShow(.resume(afterBackground: .seconds(-60))))
    }

    @Test("OP-2: route after max(2.0 s, data ready), hard cap 3.0 s", arguments: [
        (0.0, true, false), (1.999, true, false), (2.0, true, true), (2.5, true, true),
        (0.0, false, false), (2.0, false, false), (2.999, false, false), (3.0, false, true), (10.0, false, true),
        (-1.0, true, false),
    ])
    func shouldRoute(_ seconds: Double, _ ready: Bool, _ expected: Bool) {
        #expect(Opening.shouldRoute(elapsed: .seconds(seconds), ready: ready) == expected)
    }

    @Test("OP-2: a tap advances only after 0.5 s", arguments: [
        (0.0, false), (0.499, false), (0.5, true), (2.5, true), (-0.1, false),
    ])
    func tap(_ seconds: Double, _ expected: Bool) {
        #expect(Opening.canAdvanceOnTap(elapsed: .seconds(seconds)) == expected)
    }

    @Test("OP-2: the route time is max(2.0 s, ready) capped at 3.0 s", arguments: [
        (0.3, 2.0), (2.0, 2.0), (2.4, 2.4), (3.0, 3.0), (3.5, 3.0), (-1.0, 2.0),
    ])
    func routeTime(_ readyAt: Double, _ expected: Double) {
        #expect(Opening.routeTime(readyAt: .seconds(readyAt)) == .seconds(expected))
    }

    @Test("OP-2: with no data yet, the route time is the 3.0 s cap")
    func routeTimeWithoutData() {
        #expect(Opening.routeTime(readyAt: nil) == .seconds(3))
    }

    @Test("shouldRoute agrees with routeTime over 0 to 4 s for any ready time")
    func consistency() {
        for readyTenths in 0...40 {
            let readyAt = Duration.milliseconds(readyTenths * 100)
            for elapsedMs in stride(from: 0, through: 4000, by: 50) {
                let elapsed = Duration.milliseconds(elapsedMs)
                let ready = elapsed >= readyAt
                let routeTime = Opening.routeTime(readyAt: readyAt)
                #expect(Opening.shouldRoute(elapsed: elapsed, ready: ready) == (elapsed >= routeTime))
            }
        }
    }

    @Test("Timings match PRD §6.0")
    func timings() {
        #expect(Opening.minimumDisplay == .seconds(2))
        #expect(Opening.hardCap == .seconds(3))
        #expect(Opening.minimumBeforeTap == .milliseconds(500))
        #expect(Opening.resumeThreshold == .seconds(30 * 60))
    }
}
