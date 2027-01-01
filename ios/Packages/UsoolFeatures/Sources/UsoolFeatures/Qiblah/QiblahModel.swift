import Foundation
import Observation
import UsoolData
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// Where the qiblah is worked out from: the chosen city, or the phone's position after "Use my location".
struct QiblahPlace: Equatable {
    /// The city's name; nil for the phone's position, which is shown as its rounded coordinates.
    let name: String?
    let coordinate: Qiblah.Coordinate
    /// True after "Use my location": the position came from the phone, rounded to 2 dp.
    let isPhone: Bool

    init(name: String?, coordinate: Qiblah.Coordinate, isPhone: Bool) {
        self.name = name
        self.coordinate = coordinate
        self.isPhone = isPhone
    }

    /// The chosen city from the profile; nil when no place is set.
    init?(profile: ProfileRecord) {
        guard let latitude = profile.latitude, let longitude = profile.longitude,
              let coordinate = Qiblah.Coordinate(latitude: latitude, longitude: longitude) else { return nil }
        self.init(name: profile.placeName, coordinate: coordinate, isPhone: false)
    }
}

/// The Qiblah compass (PRD 6.11, prototype/Qibla.dc.html). The bearing and distance come from `UsoolDomain`, the
/// heading from `UsoolPlatform`. The rose follows the compass, or the manual dial when there is no compass, always
/// the short way round (`Qiblah.RoseAngle`), and "aligned" has the domain's hysteresis (`Qiblah.AlignmentTracker`).
///
/// "Use my location" changes the place for this screen only, as in the frame; the app's place is set in Settings.
@MainActor
@Observable
final class QiblahModel {
    /// What is turning the rose.
    enum Source: Equatable {
        /// Nothing yet: the rose rests and the bearing shows.
        case off
        /// The phone's compass.
        case compass
        /// The manual dial ("No compass here? Turn the dial to try it").
        case dial
    }

    /// The one line under the buttons, as in the frame.
    enum Note: Equatable {
        case waiting, noReading, noCompass, magnetic, finding, locationNotShared
    }

    private(set) var place: QiblahPlace
    private(set) var source = Source.off
    private(set) var heading: Double = 0
    private(set) var roseDegrees: Double = 0
    private(set) var instruction: Qiblah.Instruction?
    private(set) var note: Note?
    /// True once "Use my location" has found the phone ("Location updated").
    private(set) var isLocated = false
    /// The location explanation is showing, before the system asks (G2-18).
    private(set) var asksForLocation = false

    private let compass: any HeadingProviding
    private let location: any LocationProviding
    private let wait: @Sendable (Duration) async -> Void
    private var rose = Qiblah.RoseAngle()
    private var tracker = Qiblah.AlignmentTracker()

    /// - Parameter wait: how the 3 seconds before "no compass reading" pass; tests return at once.
    init(
        place: QiblahPlace, heading: any HeadingProviding, location: any LocationProviding,
        wait: @escaping @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.place = place
        compass = heading
        self.location = location
        self.wait = wait
    }

    var bearing: Double { Qiblah.bearing(from: place.coordinate) }
    var distanceKm: Double { Qiblah.distanceKm(from: place.coordinate) }
    var compassPoint: Qiblah.CompassPoint { Qiblah.compassPoint(forBearing: bearing) }

    var status: QiblahDial.Status {
        guard source != .off else { return .off }
        return instruction == .facingQiblah ? .aligned : .turning
    }

    /// The signed turn to face the qiblah, positive to the right; 0 while off.
    var turnDegrees: Double {
        guard source != .off, let turn = Qiblah.turn(bearing: bearing, heading: heading) else { return 0 }
        return turn.offset
    }

    /// "Turn on compass" shows until the compass sends a heading.
    var showsStart: Bool { source != .compass }
    /// The manual dial shows until the compass sends a heading, as in the frame.
    var showsDial: Bool { source != .compass }

    // MARK: Heading

    /// Turns the compass on and follows it until the readings end or the task is cancelled. Says so when this phone
    /// has no compass, and when no reading has come after 3 seconds.
    func startCompass() async {
        guard compass.isHeadingAvailable else {
            note = .noCompass
            return
        }
        note = .waiting
        // The app runs in portrait only, so the top of the screen is always ahead.
        compass.setInterfaceOrientation(.portrait)
        let wait = self.wait
        let timeout = Task { @MainActor [weak self] in
            await wait(.seconds(3))
            guard !Task.isCancelled, let self, self.source != .compass else { return }
            self.note = .noReading
        }
        for await reading in compass.readings() {
            follow(reading.heading, from: .compass)
            note = reading.reference == .magneticNorth ? .magnetic : nil
        }
        // Readings end when the screen closes (this task is cancelled), or, scripted, when the script runs out.
        await withTaskCancellationHandler { await timeout.value } onCancel: { timeout.cancel() }
    }

    /// The compass went off (the screen closed): the rose comes to rest at the nearest whole turn.
    func stopCompass() {
        guard source == .compass else { return }
        source = .off
        instruction = nil
        tracker = Qiblah.AlignmentTracker()
        roseDegrees = rose.rest()
        if note == .magnetic || note == .waiting { note = nil }
    }

    /// The manual dial, 0 to 359 degrees from north.
    func turnDial(to degrees: Double) {
        follow(degrees, from: .dial)
    }

    private func follow(_ newHeading: Double, from newSource: Source) {
        source = newSource
        heading = newHeading
        roseDegrees = rose.follow(heading: newHeading)
        instruction = tracker.instruction(from: place.coordinate, heading: newHeading)
    }

    // MARK: Location

    /// "Use my location": the phone's position when allowed; the explanation first when not asked yet; otherwise the
    /// chosen city stays and the note says so.
    func useMyLocation() async {
        switch location.authorization {
        case .whenInUse: await locate()
        case .notDetermined: asksForLocation = true
        case .denied, .restricted: note = .locationNotShared
        }
    }

    /// The explanation's continue action: the system asks, then the phone is located if allowed.
    func allowLocation() async {
        asksForLocation = false
        if await location.requestWhenInUseAuthorization() == .whenInUse {
            await locate()
        } else {
            note = .locationNotShared
        }
    }

    /// The explanation's other action: the chosen city stays.
    func declineLocation() {
        asksForLocation = false
        note = .locationNotShared
    }

    private func locate() async {
        note = .finding
        do {
            let fix = try await location.currentLocation()
            guard let coordinate = Qiblah.Coordinate(latitude: fix.latitude, longitude: fix.longitude) else {
                note = .locationNotShared
                return
            }
            place = QiblahPlace(name: nil, coordinate: coordinate, isPhone: true)
            isLocated = true
            note = nil
            if source != .off { follow(heading, from: source) }
        } catch {
            note = .locationNotShared
        }
    }
}
