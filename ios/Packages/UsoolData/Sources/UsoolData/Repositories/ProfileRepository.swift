import Foundation
import SwiftData

/// A copy of the profile row that views and view models can hold. Never the model itself.
public struct ProfileRecord: Sendable, Equatable {
    public var startPoint: String?
    public var school: String
    public var intention: String?
    public var welcomeCompletedAt: Date?
    public var tourCompletedAt: Date?
    public var locationMode: String
    public var placeName: String?
    /// Device only. Never sent anywhere.
    public var latitude: Double?
    /// Device only. Never sent anywhere.
    public var longitude: Double?
    public var timeZoneId: String?
    public var calcMethod: Int
    public var createdAt: Date

    public init(
        startPoint: String? = nil,
        school: String,
        intention: String? = nil,
        welcomeCompletedAt: Date? = nil,
        tourCompletedAt: Date? = nil,
        locationMode: String,
        placeName: String? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil,
        timeZoneId: String? = nil,
        calcMethod: Int = 2,
        createdAt: Date
    ) {
        self.startPoint = startPoint
        self.school = school
        self.intention = intention
        self.welcomeCompletedAt = welcomeCompletedAt
        self.tourCompletedAt = tourCompletedAt
        self.locationMode = locationMode
        self.placeName = placeName
        self.latitude = latitude
        self.longitude = longitude
        self.timeZoneId = timeZoneId
        self.calcMethod = calcMethod
        self.createdAt = createdAt
    }

    /// Redacted: `intention`, coordinates and the place name are private and must not reach a log, a crash
    /// report or a debugger transcript (CLAUDE.md rule 2).
    public var description: String {
        "ProfileRecord(school: \(school), locationMode: \(locationMode), calcMethod: \(calcMethod), "
            + "intention: <redacted>, coordinates: <redacted>, placeName: <redacted>)"
    }

    public var debugDescription: String { description }

    public var customMirror: Mirror {
        let shown: KeyValuePairs<String, Any> = [
            "school": school, "locationMode": locationMode, "calcMethod": calcMethod,
        ]
        return Mirror(self, children: shown, displayStyle: .struct)
    }

    init(_ model: Profile) {
        self.init(
            startPoint: model.startPoint, school: model.school, intention: model.intention,
            welcomeCompletedAt: model.welcomeCompletedAt, tourCompletedAt: model.tourCompletedAt,
            locationMode: model.locationMode, placeName: model.placeName, latitude: model.latitude,
            longitude: model.longitude, timeZoneId: model.timeZoneId, calcMethod: model.calcMethod,
            createdAt: model.createdAt
        )
    }

    func apply(to model: Profile) {
        model.startPoint = startPoint
        model.school = school
        model.intention = intention
        model.welcomeCompletedAt = welcomeCompletedAt
        model.tourCompletedAt = tourCompletedAt
        model.locationMode = locationMode
        model.placeName = placeName
        model.latitude = latitude
        model.longitude = longitude
        model.timeZoneId = timeZoneId
        model.calcMethod = calcMethod
        model.createdAt = createdAt
    }
}

/// The one user profile.
public actor ProfileRepository {
    private let context: ModelContext

    public init(container: ModelContainer) {
        context = ModelContext(container)
    }

    public func profile() -> ProfileRecord? {
        (try? context.fetch(FetchDescriptor<Profile>()))?.first.map(ProfileRecord.init)
    }

    /// Creates the profile, or updates it if one exists. There is never more than one row.
    public func save(_ record: ProfileRecord) throws {
        if let existing = try context.fetch(FetchDescriptor<Profile>()).first {
            record.apply(to: existing)
        } else {
            let model = Profile(school: record.school, locationMode: record.locationMode, createdAt: record.createdAt)
            record.apply(to: model)
            context.insert(model)
        }
        try context.save()
    }
}

// Redacted printing: `intention`, coordinates and the place name are private and must not reach a log, a crash
// report or a debugger transcript (CLAUDE.md rule 2).
extension ProfileRecord: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {}
