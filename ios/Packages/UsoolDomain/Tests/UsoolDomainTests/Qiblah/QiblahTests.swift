import Foundation
import Testing
@testable import UsoolDomain

/// One row of the QA §4.3 qiblah table (great-circle bearing, haversine distance, R = 6371 km).
struct QiblahReference: Sendable, CustomTestStringConvertible {
    let id: String
    let city: String
    let lat: Double
    let lon: Double
    /// Degrees from true north.
    let bearing: Double
    /// Kilometres.
    let distance: Double

    var testDescription: String { "\(id) \(city)" }

    /// Copied from docs/13-qa-and-testing-plan.md §4.3. Never adjust a value to make a test pass.
    static let table: [QiblahReference] = [
        .init(id: "QB-1", city: "Toronto", lat: 43.6532, lon: -79.3832, bearing: 54.6, distance: 10496),
        .init(id: "QB-2", city: "Montreal", lat: 45.5019, lon: -73.5674, bearing: 58.7, distance: 9998),
        .init(id: "QB-3", city: "Vancouver", lat: 49.2827, lon: -123.1207, bearing: 16.7, distance: 11974),
        .init(id: "QB-4", city: "Edmonton", lat: 53.5461, lon: -113.4938, bearing: 25.3, distance: 11293),
        .init(id: "QB-5", city: "Iqaluit", lat: 63.7467, lon: -68.5170, bearing: 64.3, distance: 8738),
        .init(id: "QB-6", city: "New York", lat: 40.7128, lon: -74.0060, bearing: 58.5, distance: 10306),
        .init(id: "QB-7", city: "Los Angeles", lat: 34.0522, lon: -118.2437, bearing: 23.9, distance: 13424),
        .init(id: "QB-8", city: "London", lat: 51.5072, lon: -0.1276, bearing: 119.0, distance: 4794),
        .init(id: "QB-9", city: "Cape Town", lat: -33.9249, lon: 18.4241, bearing: 23.4, distance: 6558),
        .init(id: "QB-10", city: "Jakarta", lat: -6.2088, lon: 106.8456, bearing: 295.2, distance: 7920),
        .init(id: "QB-11", city: "Sydney", lat: -33.8688, lon: 151.2093, bearing: 277.5, distance: 13236),
        .init(id: "QB-12", city: "Medina", lat: 24.4686, lon: 39.6142, bearing: 176.3, distance: 339),
    ]
}

private func point(_ latitude: Double, _ longitude: Double) -> Qiblah.Coordinate {
    Qiblah.Coordinate(latitude: latitude, longitude: longitude)!
}

private let toronto = point(43.6532, -79.3832)

@Suite("Qiblah")
struct QiblahTests {
    // MARK: QA §4.3 reference table

    @Test("QB-1 to QB-12: bearing within 0.1° and distance within 1 km", arguments: QiblahReference.table)
    func referenceTable(_ row: QiblahReference) {
        let from = point(row.lat, row.lon)
        #expect(abs(Qiblah.bearing(from: from) - row.bearing) <= 0.1)
        #expect(abs(Qiblah.distanceKm(from: from) - row.distance) <= 1)
        #expect(Qiblah.isAtKaabah(from) == false)
    }

    @Test("QB-13: at the Kaʿbah the bearing is defined, the distance is 0 km and the state is at the Kaʿbah")
    func atTheKaabah() {
        let kaabah = point(21.4225, 39.8262)
        let bearing = Qiblah.bearing(from: kaabah)
        #expect(bearing.isFinite)
        #expect((0..<360).contains(bearing))
        #expect(Qiblah.distanceKm(from: kaabah) == 0)
        #expect(Qiblah.isAtKaabah(kaabah))
        #expect(Qiblah.instruction(from: kaabah, heading: 123) == .atKaabah)
        #expect(Qiblah.Instruction.atKaabah.catalogKey == "You're at the Kaʿbah")
    }

    @Test("QB-13: at the Kaʿbah the state shows with no compass heading too", arguments: [
        Double.nan, .infinity, -.infinity,
    ])
    func atTheKaabahWithoutHeading(_ noHeading: Double) {
        #expect(Qiblah.instruction(from: point(21.4225, 39.8262), heading: noHeading) == .atKaabah)
        #expect(Qiblah.instruction(from: point(21.4229, 39.8262), heading: noHeading) == .atKaabah)
        #expect(Qiblah.instruction(from: point(21.4230, 39.8262), heading: noHeading) == nil)
    }

    @Test("QB-14: Toronto bearing 54.6°, heading 45° says Turn right 10°; heading 52° is aligned")
    func torontoTurn() throws {
        for bearing in [54.6, Qiblah.bearing(from: toronto)] {
            let turning = try #require(Qiblah.turn(bearing: bearing, heading: 45))
            #expect(turning.isAligned == false)
            #expect(turning.instruction == .turnRight(degrees: 10))
            #expect(String(format: turning.instruction.catalogKey, turning.instruction.degrees) == "Turn right 10°")

            let aligned = try #require(Qiblah.turn(bearing: bearing, heading: 52))
            #expect(aligned.isAligned)
            #expect(aligned.instruction == .facingQiblah)
            #expect(aligned.instruction.catalogKey == "You're facing the qiblah")
        }
        #expect(Qiblah.instruction(from: toronto, heading: 45) == .turnRight(degrees: 10))
        #expect(Qiblah.instruction(from: toronto, heading: 52) == .facingQiblah)
    }

    @Test("QB-15: heading 350° to 10° rotates the dial +20°, not −340°")
    func shortWayRound() {
        #expect(Qiblah.shortestRotation(from: 350, to: 10) == 20)
        #expect(Qiblah.shortestRotation(from: 10, to: 350) == -20)
    }

    // MARK: Turn instruction edges

    struct TurnCase: Sendable, CustomTestStringConvertible {
        let bearing: Double
        let heading: Double
        let instruction: Qiblah.Instruction
        var testDescription: String { "bearing \(bearing) heading \(heading)" }
    }

    @Test("Turn instruction table, including the 5° boundary and the 359° to 1° wrap", arguments: [
        TurnCase(bearing: 54.6, heading: 49.6, instruction: .facingQiblah),
        TurnCase(bearing: 54.6, heading: 59.6, instruction: .facingQiblah),
        TurnCase(bearing: 54.6, heading: 49.5, instruction: .turnRight(degrees: 5)),
        TurnCase(bearing: 54.6, heading: 59.7, instruction: .turnLeft(degrees: 5)),
        TurnCase(bearing: 1, heading: 359, instruction: .facingQiblah),
        TurnCase(bearing: 359, heading: 1, instruction: .facingQiblah),
        TurnCase(bearing: 10, heading: 350, instruction: .turnRight(degrees: 20)),
        TurnCase(bearing: 350, heading: 10, instruction: .turnLeft(degrees: 20)),
        TurnCase(bearing: 0, heading: 180, instruction: .turnLeft(degrees: 180)),
        TurnCase(bearing: 90, heading: -270, instruction: .facingQiblah),
        TurnCase(bearing: 90, heading: 720, instruction: .turnRight(degrees: 90)),
    ])
    func turnTable(_ row: TurnCase) throws {
        let turn = try #require(Qiblah.turn(bearing: row.bearing, heading: row.heading))
        #expect(turn.instruction == row.instruction)
        #expect(turn.isAligned == (row.instruction == .facingQiblah))
    }

    @Test("Turn keys format to the prototype's copy")
    func turnKeys() {
        #expect(String(format: Qiblah.Instruction.turnLeft(degrees: 7).catalogKey, 7) == "Turn left 7°")
        #expect(Qiblah.Instruction.turnLeft(degrees: 7).degrees == 7)
        #expect(Qiblah.Instruction.facingQiblah.degrees == 0)
        #expect(Qiblah.Instruction.atKaabah.degrees == 0)
    }

    @Test("Turn needs a real heading and bearing", arguments: [Double.nan, .infinity, -.infinity])
    func turnRejectsNonFinite(_ bad: Double) {
        #expect(Qiblah.turn(bearing: bad, heading: 10) == nil)
        #expect(Qiblah.turn(bearing: 10, heading: bad) == nil)
        #expect(Qiblah.instruction(from: toronto, heading: bad) == nil)
    }

    @Test("Offset is signed: positive means turn right")
    func offsetSign() throws {
        #expect(try #require(Qiblah.turn(bearing: 54.6, heading: 45)).offset > 0)
        #expect(try #require(Qiblah.turn(bearing: 45, heading: 54.6)).offset < 0)
    }

    // MARK: Short-way rotation, property style

    @Test(
        "Shortest rotation is within [−180°, 180°) and lands on the target",
        arguments: Array(stride(from: -720.0, through: 720.0, by: 45.5))
    )
    func shortestRotationProperty(_ from: Double) {
        for target in stride(from: -400.0, through: 400.0, by: 13.25) {
            let delta = Qiblah.shortestRotation(from: from, to: target)
            #expect(delta >= -180 && delta < 180)
            let landed = (from + delta - target).truncatingRemainder(dividingBy: 360)
            #expect(abs(landed) < 1e-9 || abs(abs(landed) - 360) < 1e-9)
        }
    }

    @Test("Shortest rotation edges: no move, half turn, and non-finite input")
    func shortestRotationEdges() {
        #expect(Qiblah.shortestRotation(from: 0, to: 0) == 0)
        #expect(Qiblah.shortestRotation(from: 0, to: 360) == 0)
        #expect(Qiblah.shortestRotation(from: 0, to: 180) == -180)
        #expect(Qiblah.shortestRotation(from: 359, to: 1) == 2)
        #expect(Qiblah.shortestRotation(from: 1, to: 359) == -2)
        #expect(Qiblah.shortestRotation(from: .nan, to: 10) == 0)
        #expect(Qiblah.shortestRotation(from: 10, to: .infinity) == 0)
    }

    // MARK: Geometry edges: poles, date line, antipode

    @Test("Poles: bearing defined, distance is the meridian arc")
    func poles() {
        let radiansFromNorthPole = (90 - 21.4225) * .pi / 180
        let radiansFromSouthPole = (90 + 21.4225) * .pi / 180
        for longitude in [-180.0, -90, 0, 39.8262, 90, 180] {
            let north = point(90, longitude)
            let south = point(-90, longitude)
            #expect(Qiblah.bearing(from: north).isFinite)
            #expect((0..<360).contains(Qiblah.bearing(from: north)))
            #expect((0..<360).contains(Qiblah.bearing(from: south)))
            #expect(abs(Qiblah.distanceKm(from: north) - 6371 * radiansFromNorthPole) < 1e-6)
            #expect(abs(Qiblah.distanceKm(from: south) - 6371 * radiansFromSouthPole) < 1e-6)
        }
        // From the South Pole every way is north, and the Kaʿbah's meridian is straight ahead.
        #expect(abs(Qiblah.shortestRotation(from: Qiblah.bearing(from: point(-89.999_999, 39.8262)), to: 0)) < 1e-3)
    }

    @Test("Date line: longitude 180 and −180 are the same place", arguments: [-60.0, -21.4225, 0, 21.4225, 65])
    func dateLine(_ latitude: Double) {
        let east = point(latitude, 180)
        let west = point(latitude, -180)
        #expect(abs(Qiblah.shortestRotation(from: Qiblah.bearing(from: east), to: Qiblah.bearing(from: west))) < 1e-9)
        #expect(abs(Qiblah.distanceKm(from: east) - Qiblah.distanceKm(from: west)) < 1e-9)
        let justEast = Qiblah.bearing(from: point(latitude, 179.9999))
        let justWest = Qiblah.bearing(from: point(latitude, -179.9999))
        #expect(abs(Qiblah.shortestRotation(from: justEast, to: justWest)) < 0.01)
    }

    @Test("Antipode of the Kaʿbah: bearing defined, distance is half the circumference")
    func antipode() {
        let antipode = point(-21.4225, 39.8262 - 180)
        #expect(Qiblah.bearing(from: antipode).isFinite)
        #expect((0..<360).contains(Qiblah.bearing(from: antipode)))
        // asin is ill-conditioned next to 1, so allow a metre here rather than a micrometre.
        #expect(abs(Qiblah.distanceKm(from: antipode) - .pi * 6371) < 1e-3)
        #expect(Qiblah.isAtKaabah(antipode) == false)
    }

    @Test("Bearing is always in [0°, 360°) over a world grid")
    func worldGrid() {
        for latitude in stride(from: -90.0, through: 90.0, by: 7.5) {
            for longitude in stride(from: -180.0, through: 180.0, by: 11.25) {
                let from = point(latitude, longitude)
                let bearing = Qiblah.bearing(from: from)
                #expect(bearing >= 0 && bearing < 360)
                let distance = Qiblah.distanceKm(from: from)
                #expect(distance >= 0 && distance <= .pi * 6371 + 1e-6)
            }
        }
    }

    // MARK: At the Kaʿbah radius

    @Test("At the Kaʿbah within 50 m, not beyond")
    func atKaabahRadius() {
        // 0.0004° of latitude is about 44 m; 0.0005° is about 56 m.
        #expect(Qiblah.isAtKaabah(point(21.4229, 39.8262)))
        #expect(Qiblah.isAtKaabah(point(21.4230, 39.8262)) == false)
        #expect(Qiblah.instruction(from: point(21.4230, 39.8262), heading: 0) != .atKaabah)
        #expect(Qiblah.atKaabahRadiusKm == 0.05)
    }

    // MARK: Coordinates

    @Test("Coordinates reject impossible latitudes and non-finite values")
    func coordinateValidation() {
        #expect(Qiblah.Coordinate(latitude: 90.0001, longitude: 0) == nil)
        #expect(Qiblah.Coordinate(latitude: -90.0001, longitude: 0) == nil)
        #expect(Qiblah.Coordinate(latitude: .nan, longitude: 0) == nil)
        #expect(Qiblah.Coordinate(latitude: 0, longitude: .infinity) == nil)
        #expect(Qiblah.Coordinate(latitude: 0, longitude: .nan) == nil)
        #expect(Qiblah.Coordinate(latitude: 90, longitude: 540) != nil)
        #expect(Qiblah.kaabah == point(21.4225, 39.8262))
    }

    // MARK: Compass point ("54.6° from north, NE")

    @Test("Compass point for a bearing", arguments: [
        (0.0, Qiblah.CompassPoint.north), (22.4, .north), (22.5, .northEast), (54.6, .northEast),
        (119.0, .southEast), (176.3, .south), (23.4, .northEast), (277.5, .west), (295.2, .northWest),
        (337.4, .northWest), (337.5, .north), (359.9, .north), (360, .north), (-45, .northWest), (.nan, .north),
    ])
    func compassPoint(_ bearing: Double, _ expected: Qiblah.CompassPoint) {
        #expect(Qiblah.compassPoint(forBearing: bearing) == expected)
    }

    @Test("Angles normalise into [0°, 360°) with no negative zero", arguments: [
        (-0.0, 0.0), (0, 0), (360, 0), (720, 0), (-360, 0), (-90, 270), (450, 90), (359.5, 359.5), (-1e-14, 0),
    ])
    func normalizedAngles(_ input: Double, _ expected: Double) {
        let value = Qiblah.normalized(input)
        #expect(value == expected)
        #expect(value.sign == .plus)
    }

    @Test("Compass point abbreviations match the prototype")
    func compassAbbreviations() {
        #expect(Qiblah.CompassPoint.allCases.map(\.abbreviation) == ["N", "NE", "E", "SE", "S", "SW", "W", "NW"])
        #expect(Qiblah.compassPoint(forBearing: Qiblah.bearing(from: toronto)).abbreviation == "NE")
    }
}
