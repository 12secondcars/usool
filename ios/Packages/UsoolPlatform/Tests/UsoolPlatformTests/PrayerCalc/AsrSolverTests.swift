import Foundation
import Testing
@testable import UsoolPlatform

/// `AsrSolver` on its own: the target altitude the shadow rule gives, the instant the sun reaches it, and the days
/// it refuses rather than guess.
@Suite("ʿAsr solver: the shadow rule solved for the instant")
struct AsrSolverTests {
    typealias Calculator = AdhanPrayerCalculator
    typealias Factor = AsrSolver.ShadowFactor

    @Test("The shadow factors are named inputs: 1, and 2 by the Hanafi reckoning")
    func factors() {
        #expect(Factor.allCases.map(\.rawValue) == [1, 2])
    }

    /// Plain geometry: an object of length 1 under a sun `h` degrees up casts a shadow cot(h) long. At a noon
    /// altitude of 45° the noon shadow is 1, so ʿAsr's shadow is 2 (factor 1) or 3 (factor 2), with the sun at
    /// arctan(1/2) or arctan(1/3). With the sun overhead there is no noon shadow: 1 or 2, so 45° or arctan(1/2).
    @Test("The target altitude is arccot(factor + cot(noon altitude))", arguments: [
        (45.0, Factor.one, atan(1.0 / 2)), (45.0, Factor.two, atan(1.0 / 3)),
        (90.0, Factor.one, Double.pi / 4), (90.0, Factor.two, atan(1.0 / 2)),
    ])
    func target(noonAltitude: Double, factor: Factor, radians: Double) throws {
        let target = try #require(AsrSolver.targetAltitude(noonAltitude: noonAltitude, factor: factor))
        #expect(abs(target - radians * 180 / Double.pi) < 1e-9, "\(target)°")
    }

    @Test("With the sun's centre not above the horizon at noon there is no noon shadow, so no target",
          arguments: [0.0, -0.4, -5])
    func noNoonShadow(noonAltitude: Double) {
        #expect(AsrSolver.targetAltitude(noonAltitude: noonAltitude, factor: .one) == nil)
        #expect(AsrSolver.targetAltitude(noonAltitude: noonAltitude, factor: .two) == nil)
    }

    @Test("Pinned cities: the solver's noon is the sun's, its unrounded ʿAsr the judge's, and the day shows it rounded",
          arguments: AdhanAsrTests.pinned, Factor.allCases)
    func pinned(_ place: AdhanAsrTests.Pinned, factor: Factor) throws {
        let zone = try #require(TimeZone(identifier: place.zone))
        let day = try #require(Calculator().day(
            on: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        ))
        let request = try #require(Calculator.Request(
            date: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        ))
        let solver = try #require(Calculator.asrSolver(request))
        let noon = SolarOracle.noon(near: day.zuhr, latitude: place.latitude, longitude: place.longitude)
        #expect(abs(solver.noonAltitude - noon.altitude) <= AdhanAngleGuardTests.oracleSlack, "\(solver.noonAltitude)°")
        #expect(abs(solver.noon.timeIntervalSince(noon.instant)) <= 10, "\(solver.noon), the sun's \(noon.instant)")
        let exact = try #require(solver.asr(factor, before: day.maghrib))
        let judge = try #require(SolarOracle.asr(
            factor: Double(factor.rawValue), noon: noon, latitude: place.latitude, longitude: place.longitude
        ))
        #expect(abs(exact.timeIntervalSince(judge)) <= AdhanAsrTests.judgeSlack, "\(exact), the judge's \(judge)")
        #expect(AdhanAsrTests.shown(day, factor: factor.rawValue) == Calculator.roundedAsAdhan(exact))
    }

    /// At 67°N on 21 Dec 2027 the sun's upper edge, lifted by refraction, clears the horizon (Adhan's sunrise and
    /// sunset are where its centre is 50′ below), but its centre stays about 0.4° below the horizon all day.
    @Test("67°N, 21 Dec 2027: Adhan has times, but the sun's centre stays below the horizon, so the day is refused")
    func noNoonShadowRefusesTheDay() throws {
        let (latitude, longitude) = (67.0, -68.5170)
        let date = DateComponents(year: 2027, month: 12, day: 21)
        let zone = try #require(TimeZone(secondsFromGMT: -5 * 3_600))
        let request = try #require(Calculator.Request(
            date: date, latitude: latitude, longitude: longitude, timeZone: zone, method: .isna
        ))
        let run = try #require(Calculator.adhanRun(request))
        let noon = SolarOracle.noon(near: run.zuhr, latitude: latitude, longitude: longitude)
        #expect(noon.altitude < -0.3, "the sun's centre at noon: \(noon.altitude)°")
        let solver = try #require(Calculator.asrSolver(request))
        #expect(solver.noonAltitude < 0)
        #expect(solver.asr(.one, before: run.maghrib) == nil)
        #expect(solver.asr(.two, before: run.maghrib) == nil)
        #expect(Calculator().day(
            on: date, latitude: latitude, longitude: longitude, timeZone: zone, method: .isna
        ) == nil)
    }

    /// Termination is true by construction: each search stops after `iterationCap` steps whether or not it has
    /// converged, and one that has not converged gives nil, never a guess. A precision below zero is one no interval
    /// can meet, so without the cap these would never end.
    @Test("Both searches stop at their cap: a precision no interval can meet gives nil, not an endless loop")
    func searchesStopAtTheirCap() throws {
        let place = AdhanAsrTests.pinned[4]
        let zone = try #require(TimeZone(identifier: place.zone))
        let noonish = try #require(Calculator().day(
            on: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        )).zuhr
        func altitude(_ instant: Date) -> Double {
            SunAltitude.degrees(at: instant, latitude: place.latitude, longitude: place.longitude)
        }
        let (low, high) = (noonish.addingTimeInterval(-600), noonish.addingTimeInterval(600))
        #expect(AsrSolver.highest(between: low, and: high, precision: -1, altitude: altitude) == nil)
        #expect(AsrSolver.highest(between: low, and: high, cap: 5, altitude: altitude) == nil)
        let noon = try #require(AsrSolver.highest(between: low, and: high, altitude: altitude))
        #expect(abs(noon.timeIntervalSince(noonish)) <= 180)

        let evening = noon.addingTimeInterval(6 * 3_600)
        let target = altitude(noon) - 10
        #expect(AsrSolver.crossing(from: noon, to: evening, target: target, precision: -1, altitude: altitude) == nil)
        #expect(AsrSolver.crossing(from: noon, to: evening, target: target, cap: 5, altitude: altitude) == nil)
        let crossing = try #require(AsrSolver.crossing(from: noon, to: evening, target: target, altitude: altitude))
        #expect(abs(altitude(crossing) - target) < 1e-4)
        // The real searches converge well inside the cap: golden section narrows a 20 min window to `precision` in
        // 29 steps, and bisection halves a day to it in 27.
        #expect(AsrSolver.iterationCap >= 40)
    }

    @Test("A bound the sun does not get down to the target by, or one before noon, gives no ʿAsr")
    func noCrossingBeforeTheBound() throws {
        let place = AdhanAsrTests.pinned[4]
        let zone = try #require(TimeZone(identifier: place.zone))
        let day = try #require(Calculator().day(
            on: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        ))
        let request = try #require(Calculator.Request(
            date: place.date, latitude: place.latitude, longitude: place.longitude, timeZone: zone, method: .isna
        ))
        let solver = try #require(Calculator.asrSolver(request))
        for factor in Factor.allCases {
            #expect(solver.asr(factor, before: solver.noon.addingTimeInterval(60 * 60)) == nil)
            #expect(solver.asr(factor, before: solver.noon.addingTimeInterval(-60)) == nil)
            #expect(solver.asr(factor, before: day.maghrib) != nil)
        }
    }
}
