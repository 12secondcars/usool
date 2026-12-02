import Foundation
import SwiftData

// The models app code uses. Each typealias moves to the newest schema version when one is added.
public typealias Profile = UsoolSchemaV1.Profile
public typealias LessonProgress = UsoolSchemaV1.LessonProgress
public typealias CheckinAttempt = UsoolSchemaV1.CheckinAttempt
public typealias ReflectionNote = UsoolSchemaV1.ReflectionNote
public typealias PrayerLogEntry = UsoolSchemaV1.PrayerLogEntry
public typealias DhikrLog = UsoolSchemaV1.DhikrLog
public typealias HeartCheckin = UsoolSchemaV1.HeartCheckin
public typealias PrayerTimesCache = UsoolSchemaV1.PrayerTimesCache
public typealias RemoteCache = UsoolSchemaV1.RemoteCache
public typealias NotificationSchedule = UsoolSchemaV1.NotificationSchedule

/// The first on-device schema (PRD §5.2). Frozen once released: any change is a new `VersionedSchema`
/// with a stage in `UsoolMigrationPlan` and a test that opens a store written by this version.
///
/// Enumerated values are stored as their raw `String`/`Int` so they can take part in uniqueness
/// constraints and predicates; repositories map them to typed values.
public enum UsoolSchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            Profile.self, LessonProgress.self, CheckinAttempt.self, ReflectionNote.self, PrayerLogEntry.self,
            DhikrLog.self, HeartCheckin.self, PrayerTimesCache.self, RemoteCache.self, NotificationSchedule.self,
        ]
    }

    /// The one user profile.
    @Model
    public final class Profile {
        /// `new` | `months` | `refresh` (content `StartPoint`); nil until Welcome sets it.
        public var startPoint: String?
        /// `hanafi` | `maliki` | `shafii` | `hanbali` | `unsure`.
        public var school: String
        public var intention: String?
        public var welcomeCompletedAt: Date?
        public var tourCompletedAt: Date?
        /// `device` | `city` | `none`.
        public var locationMode: String
        public var placeName: String?
        /// Full-precision latitude. **Device only:** never sent anywhere, never logged, never in analytics.
        /// Anything that leaves the phone uses the 2 dp `PrayerTimesCache.areaKey` instead.
        public var latitude: Double?
        /// Full-precision longitude. **Device only:** see `latitude`.
        public var longitude: Double?
        public var timeZoneId: String?
        /// islamicapi.com calculation method; 2 = ISNA.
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
    }

    @Model
    public final class LessonProgress {
        @Attribute(.unique) public var lessonId: String
        /// `notStarted` | `inProgress` | `completed`.
        public var status: String
        public var startedAt: Date?
        public var completedAt: Date?
        public var lastBlockId: String?
        public var contentVersion: String

        public init(
            lessonId: String,
            status: String,
            startedAt: Date? = nil,
            completedAt: Date? = nil,
            lastBlockId: String? = nil,
            contentVersion: String
        ) {
            self.lessonId = lessonId
            self.status = status
            self.startedAt = startedAt
            self.completedAt = completedAt
            self.lastBlockId = lastBlockId
            self.contentVersion = contentVersion
        }
    }

    @Model
    public final class CheckinAttempt {
        public var lessonId: String
        public var attemptNo: Int
        public var score: Int
        public var total: Int
        /// The chosen option index per question.
        public var answers: [Int]
        public var createdAt: Date

        public init(lessonId: String, attemptNo: Int, score: Int, total: Int, answers: [Int], createdAt: Date) {
            self.lessonId = lessonId
            self.attemptNo = attemptNo
            self.score = score
            self.total = total
            self.answers = answers
            self.createdAt = createdAt
        }
    }

    /// Private reflection. Behind the Face ID lock when it is on; never synced or sent in the MVP.
    @Model
    public final class ReflectionNote {
        @Attribute(.unique) public var lessonId: String
        public var text: String
        public var updatedAt: Date

        public init(lessonId: String, text: String, updatedAt: Date) {
            self.lessonId = lessonId
            self.text = text
            self.updatedAt = updatedAt
        }
    }

    /// One prayer marked as prayed. Unmarking deletes the entry.
    @Model
    public final class PrayerLogEntry {
        #Unique<PrayerLogEntry>([\.date, \.prayer])

        /// Local civil date, `YYYY-MM-DD`.
        public var date: String
        /// `fajr` | `zuhr` | `asr` | `maghrib` | `isha`.
        public var prayer: String
        public var markedAt: Date

        public init(date: String, prayer: String, markedAt: Date) {
            self.date = date
            self.prayer = prayer
            self.markedAt = markedAt
        }
    }

    @Model
    public final class DhikrLog {
        #Unique<DhikrLog>([\.date, \.kind])

        /// Local civil date, `YYYY-MM-DD`.
        public var date: String
        /// `salawat`.
        public var kind: String
        public var count: Int

        public init(date: String, kind: String, count: Int) {
            self.date = date
            self.kind = kind
            self.count = count
        }
    }

    @Model
    public final class HeartCheckin {
        /// `obey` | `slip` | `ease` | `hardship`.
        public var state: String
        public var createdAt: Date

        public init(state: String, createdAt: Date) {
            self.state = state
            self.createdAt = createdAt
        }
    }

    /// One day of prayer times for an area, method and school.
    @Model
    public final class PrayerTimesCache {
        #Unique<PrayerTimesCache>([\.date, \.areaKey, \.method, \.school])

        /// Local civil date, `YYYY-MM-DD`.
        public var date: String
        /// Latitude and longitude rounded to 2 dp, e.g. `43.65,-79.38`.
        public var areaKey: String
        public var method: Int
        /// 1 = standard ʿAsr, 2 = Hanafi ʿAsr.
        public var school: Int
        /// The day's times as JSON.
        public var payload: Data
        /// `api` | `device`.
        public var source: String
        public var fetchedAt: Date

        public init(
            date: String,
            areaKey: String,
            method: Int,
            school: Int,
            payload: Data,
            source: String,
            fetchedAt: Date
        ) {
            self.date = date
            self.areaKey = areaKey
            self.method = method
            self.school = school
            self.payload = payload
            self.source = source
            self.fetchedAt = fetchedAt
        }
    }

    /// Cached server responses: nisab, directory, config.
    @Model
    public final class RemoteCache {
        @Attribute(.unique) public var key: String
        public var payload: Data
        public var fetchedAt: Date
        public var expiresAt: Date

        public init(key: String, payload: Data, fetchedAt: Date, expiresAt: Date) {
            self.key = key
            self.payload = payload
            self.fetchedAt = fetchedAt
            self.expiresAt = expiresAt
        }
    }

    /// A scheduled local notification. Rebuilt whenever times or preferences change.
    @Model
    public final class NotificationSchedule {
        /// `fajr` | `zuhr` | `asr` | `maghrib` | `isha`.
        public var prayer: String
        public var fireAt: Date
        public var requestId: String

        public init(prayer: String, fireAt: Date, requestId: String) {
            self.prayer = prayer
            self.fireAt = fireAt
            self.requestId = requestId
        }
    }
}
