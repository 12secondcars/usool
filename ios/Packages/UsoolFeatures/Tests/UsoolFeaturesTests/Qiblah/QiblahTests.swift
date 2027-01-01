import Foundation
import Testing
import UsoolDomain
import UsoolPlatform
import UsoolUI
@testable import UsoolFeatures

// G3-12, the Qiblah compass (PRD 6.11, prototype/Qibla.dc.html): the bearing and distance from the chosen city,
// the live heading turning the rose the short way, the manual dial, the failure lines, and "Use my location".

@MainActor
@Suite("Qiblah compass")
struct QiblahTests {
    private static let toronto = QiblahPlace(
        name: "Toronto", coordinate: Qiblah.Coordinate(latitude: 43.6532, longitude: -79.3832)!, isPhone: false
    )

    /// Records the waits the model asks for and returns at once.
    private final class Waits: @unchecked Sendable {
        var asked: [Duration] = []
    }

    private func model(
        heading: [HeadingSample] = [], hasCompass: Bool = true,
        location: ScriptedLocationProvider = ScriptedLocationProvider(authorization: .denied, results: []),
        waits: Waits = Waits()
    ) -> QiblahModel {
        QiblahModel(
            place: Self.toronto,
            heading: ScriptedHeadingProvider(samples: heading, isHeadingAvailable: hasCompass),
            location: location,
            wait: { waits.asked.append($0) }
        )
    }

    private func content() throws -> QiblahContent { QiblahContent(copy: try CatalogFixture.copy()) }

    private static func sample(_ degrees: Double) -> HeadingSample {
        HeadingSample(trueHeading: degrees, magneticHeading: degrees, headingAccuracy: 5)
    }

    // MARK: The bearing

    @Test func fromTorontoTheQiblahIs54Point6DegreesNortheastAnd10496KmAway() throws {
        let model = model()
        #expect((model.bearing * 10).rounded() / 10 == 54.6)
        #expect(model.distanceKm.rounded() == 10_496)
        #expect(model.compassPoint == .northEast)
        #expect(model.place.name == "Toronto")
    }

    @Test func withTheCompassOffTheDialRestsAndAsksToTurnItOn() throws {
        let model = model()
        #expect(model.status == .off)
        #expect(model.roseDegrees == 0)
        #expect(try content().status(model.instruction, status: model.status) == "Turn on the compass to start")
        #expect(model.showsStart)
        #expect(model.showsDial)
    }

    // MARK: The manual dial

    @Test func theDialSaysWhichWayToTurnQB14() throws {
        let model = model()
        model.turnDial(to: 45)
        #expect(model.status == .turning)
        #expect(model.instruction == .turnRight(degrees: 10))
        #expect(try content().status(model.instruction, status: model.status) == "Turn right 10°")
        model.turnDial(to: 52)
        #expect(model.status == .aligned)
        #expect(try content().status(model.instruction, status: model.status) == "You’re facing the qiblah")
        model.turnDial(to: 120)
        #expect(try content().status(model.instruction, status: model.status) == "Turn left 65°")
    }

    @Test func theRoseTurnsTheShortWayRound() {
        let model = model()
        model.turnDial(to: 350)
        #expect(model.roseDegrees == 10)
        model.turnDial(to: 10)
        #expect(model.roseDegrees == -10)
    }

    // MARK: The compass

    @Test func compassReadingsTurnTheRoseAndHideTheStartButtonAndTheDial() async {
        let model = model(heading: [Self.sample(45)])
        await model.startCompass()
        #expect(model.source == .compass)
        #expect(model.instruction == .turnRight(degrees: 10))
        #expect(model.roseDegrees == -45)
        #expect(model.note == nil)
        #expect(!model.showsStart)
        #expect(!model.showsDial)
    }

    @Test func turningTheCompassOffRestsTheRoseAtTheNearestWholeTurn() async {
        let model = model(heading: [Self.sample(45)])
        await model.startCompass()
        model.stopCompass()
        #expect(model.status == .off)
        #expect(model.roseDegrees == 0)
        #expect(model.showsStart)
    }

    @Test func aPhoneWithNoCompassSaysSoAndKeepsTheDial() async throws {
        let model = model(hasCompass: false)
        await model.startCompass()
        #expect(model.note == .noCompass)
        #expect(model.status == .off)
        let line = try content().note(.noCompass, place: model.place)
        #expect(line.hasPrefix("This iPhone can't read a compass heading"))
        #expect(model.showsDial)
    }

    @Test func waitingThreeSecondsWithNoReadingSaysSo() async throws {
        let waits = Waits()
        let model = model(waits: waits)
        await model.startCompass()
        #expect(waits.asked == [.seconds(3)])
        #expect(model.note == .noReading)
        #expect(try content().note(.noReading, place: model.place).hasPrefix("This device didn't share a compass"))
    }

    @Test func whileWaitingTheNoteSaysSo() throws {
        #expect(try content().note(.waiting, place: Self.toronto) == "Waiting for the compass…")
    }

    @Test func magneticNorthSaysSoAndOffersSettings() async throws {
        let model = model(heading: [HeadingSample(trueHeading: -1, magneticHeading: 45, headingAccuracy: 10)])
        await model.startCompass()
        #expect(model.note == .magnetic)
        #expect(try content().note(.magnetic, place: model.place).hasPrefix("Location is off, so the compass"))
        #expect(model.instruction == .turnRight(degrees: 10))
    }

    // MARK: Use my location

    @Test func withLocationAllowedTheQiblahIsWorkedOutFromThePhone() async throws {
        let ottawa = RoundedCoordinate(latitude: 45.4215, longitude: -75.6972)!
        let location = ScriptedLocationProvider(authorization: .whenInUse, results: [.success(ottawa)])
        let model = model(location: location)
        await model.useMyLocation()
        #expect(model.place.isPhone)
        #expect(model.place.coordinate == Qiblah.Coordinate(latitude: 45.42, longitude: -75.7))
        let content = try content()
        #expect(content.placeName(model.place) == "45.42, -75.7")
        #expect(content.placeNote(model.place) == "your location")
        #expect(content.locate(located: model.isLocated) == "Location updated")
        #expect(model.note == nil)
    }

    @Test func notAskedYetShowsTheExplanationFirstThenAsks() async {
        let ottawa = RoundedCoordinate(latitude: 45.42, longitude: -75.7)!
        let location = ScriptedLocationProvider(authorization: .notDetermined, results: [.success(ottawa)])
        let model = model(location: location)
        await model.useMyLocation()
        #expect(model.asksForLocation)
        #expect(location.authorizationRequests == 0)
        await model.allowLocation()
        #expect(!model.asksForLocation)
        #expect(location.authorizationRequests == 1)
        #expect(model.place.isPhone)
    }

    @Test func declinedOrDeniedKeepsTheChosenCityAndSaysSo() async throws {
        let location = ScriptedLocationProvider(authorization: .notDetermined, results: [])
        let model = model(location: location)
        await model.useMyLocation()
        model.declineLocation()
        #expect(model.note == .locationNotShared)
        #expect(
            try content().note(.locationNotShared, place: model.place)
                == "Location wasn’t shared, so the qiblah is worked out from Toronto."
        )
        let denied = self.model()
        await denied.useMyLocation()
        #expect(denied.note == .locationNotShared)
        #expect(!denied.asksForLocation)
        #expect(denied.place == Self.toronto)
    }

    @Test func theChosenCityIsApproximate() throws {
        let content = try content()
        #expect(content.placeNote(Self.toronto) == "approximate")
        #expect(content.locate(located: false) == "Use my location")
    }

    // MARK: Words

    @Test func theScreensWordsComeFromTheCatalog() throws {
        let content = try content()
        #expect(content.kicker == "Prayer")
        #expect(content.title == "Qiblah compass")
        #expect(content.heading == "Find the qiblah")
        #expect(content.start == "Turn on compass")
        #expect(content.tipsTitle == "Getting an accurate reading")
        #expect(content.tips.count == 4)
        #expect(content.tipsNote.hasPrefix("Far from Makkah"))
        #expect(content.status(.atKaabah, status: .turning) == "You're at the Kaʿbah")
    }
}
