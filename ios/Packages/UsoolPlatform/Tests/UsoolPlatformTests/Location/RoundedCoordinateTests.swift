import Foundation
import Testing
@testable import UsoolPlatform

/// A fixed sequence of doubles (SplitMix64), so the property sweeps below are the same on every run.
struct SeededDoubles: Sequence, IteratorProtocol {
    var state: UInt64
    let range: ClosedRange<Double>

    mutating func next() -> Double? {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        mixed ^= mixed >> 31
        let unit = Double(mixed >> 11) / Double(UInt64(1) << 53)
        return range.lowerBound + unit * (range.upperBound - range.lowerBound)
    }
}

@Suite("G1-15 coordinates are rounded to 2 decimal places at the service boundary")
struct RoundedCoordinateTests {
    struct Row: Sendable, CustomTestStringConvertible {
        let latitude: Double
        let longitude: Double
        let key: String
        var testDescription: String { "(\(latitude), \(longitude)) → \(key)" }
    }

    /// QA §4.3 city coordinates give exactly the 2 dp values the fixture recorder sends (api/tests/fixtures/record.py).
    static let cities: [Row] = [
        Row(latitude: 43.6532, longitude: -79.3832, key: "43.65,-79.38"),
        Row(latitude: 45.5019, longitude: -73.5674, key: "45.50,-73.57"),
        Row(latitude: 49.2827, longitude: -123.1207, key: "49.28,-123.12"),
        Row(latitude: 53.5461, longitude: -113.4938, key: "53.55,-113.49"),
        Row(latitude: 63.7467, longitude: -68.5170, key: "63.75,-68.52"),
        Row(latitude: 40.7128, longitude: -74.0060, key: "40.71,-74.01"),
        Row(latitude: 51.5072, longitude: -0.1276, key: "51.51,-0.13"),
        Row(latitude: -33.9249, longitude: 18.4241, key: "-33.92,18.42"),
        Row(latitude: -6.2088, longitude: 106.8456, key: "-6.21,106.85"),
        Row(latitude: -33.8688, longitude: 151.2093, key: "-33.87,151.21"),
        Row(latitude: 21.4225, longitude: 39.8262, key: "21.42,39.83"),
    ]

    @Test("QA cities round to the recorder's 2 dp area keys", arguments: cities)
    func cityKeys(_ row: Row) throws {
        let rounded = try #require(RoundedCoordinate(latitude: row.latitude, longitude: row.longitude))
        #expect(rounded.areaKey == row.key)
    }

    /// The boundary: halves that a double holds exactly go away from zero; nothing ever reads "-0.00";
    /// values that round onto a pole or the date line stay in range.
    static let boundary: [Row] = [
        Row(latitude: 0.125, longitude: -0.125, key: "0.13,-0.13"),
        Row(latitude: 0.375, longitude: -0.375, key: "0.38,-0.38"),
        Row(latitude: 0.004, longitude: -0.004, key: "0.00,0.00"),
        Row(latitude: -0.0, longitude: 0.0, key: "0.00,0.00"),
        Row(latitude: 0.005, longitude: -0.005, key: "0.01,-0.01"),
        Row(latitude: 89.996, longitude: 179.996, key: "90.00,180.00"),
        Row(latitude: -89.996, longitude: -179.996, key: "-90.00,-180.00"),
        Row(latitude: 90, longitude: -180, key: "90.00,-180.00"),
    ]

    @Test("Rounding boundary table", arguments: boundary)
    func boundaryKeys(_ row: Row) throws {
        let rounded = try #require(RoundedCoordinate(latitude: row.latitude, longitude: row.longitude))
        #expect(rounded.areaKey == row.key)
        #expect(rounded.latitude.sign == .plus || rounded.latitude != 0)
        #expect(rounded.longitude.sign == .plus || rounded.longitude != 0)
    }

    @Test("Positions that are not on the Earth give nothing", arguments: [
        (90.0001, 0.0), (-90.5, 0.0), (0.0, 180.01), (0.0, -181.0),
        (Double.nan, 0.0), (0.0, Double.nan), (Double.infinity, 0.0), (0.0, -Double.infinity),
    ])
    func invalid(_ latitude: Double, _ longitude: Double) {
        #expect(RoundedCoordinate(latitude: latitude, longitude: longitude) == nil)
    }

    @Test("Property: never more than 2 dp, within half a hundredth, and rounding again changes nothing")
    func sweep() throws {
        let latitudes = SeededDoubles(state: 29, range: -90...90).prefix(10_000)
        let longitudes = SeededDoubles(state: 1_126, range: -180...180).prefix(10_000)
        for (latitude, longitude) in zip(latitudes, longitudes) {
            let rounded = try #require(RoundedCoordinate(latitude: latitude, longitude: longitude))
            for (raw, kept) in [(latitude, rounded.latitude), (longitude, rounded.longitude)] {
                #expect(abs(kept - raw) <= 0.005 + 1e-9)
                // The text form holds every digit the value has: nothing finer than 1/100 survives.
                #expect(Double(String(format: "%.2f", kept)) == kept)
            }
            #expect(RoundedCoordinate(latitude: rounded.latitude, longitude: rounded.longitude) == rounded)
        }
    }

    @Test("The area key is the same text UsoolDomain's PrayerPlace.areaKey makes: %.2f,%.2f, POSIX digits")
    func keyFormat() throws {
        let rounded = try #require(RoundedCoordinate(latitude: 45.5, longitude: -73.5))
        #expect(rounded.areaKey == "45.50,-73.50")
    }
}
