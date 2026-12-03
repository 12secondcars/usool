import Foundation
import SwiftData

/// "Export my data": JSON of the user's own models and nothing else.
///
/// Left out on purpose: full-precision latitude and longitude, the prayer-times and remote caches
/// (they hold the rounded area and server payloads), notification schedules and settings.
public actor DataExporter {
    public static let formatVersion = 1

    private let context: ModelContext
    private let now: @Sendable () -> Date

    public init(container: ModelContainer, now: @escaping @Sendable () -> Date = { Date() }) {
        context = ModelContext(container)
        self.now = now
    }

    public func export() throws -> Data {
        let document = ExportDocument(
            formatVersion: Self.formatVersion,
            exportedAt: now(),
            profile: try context.fetch(FetchDescriptor<Profile>()).first.map(ExportProfileRow.init),
            lessonProgress: try context.fetch(FetchDescriptor<LessonProgress>(sortBy: [SortDescriptor(\.lessonId)]))
                .map(ExportLessonProgressRow.init),
            checkinAttempts: try context.fetch(FetchDescriptor<CheckinAttempt>(
                sortBy: [SortDescriptor(\.lessonId), SortDescriptor(\.attemptNo)]
            )).map(ExportCheckinRow.init),
            reflectionNotes: try context.fetch(FetchDescriptor<ReflectionNote>(sortBy: [SortDescriptor(\.lessonId)]))
                .map(ExportReflectionRow.init),
            prayerLog: try context.fetch(FetchDescriptor<PrayerLogEntry>(
                sortBy: [SortDescriptor(\.date), SortDescriptor(\.markedAt)]
            )).map(ExportPrayerRow.init),
            dhikr: try context.fetch(FetchDescriptor<DhikrLog>(sortBy: [SortDescriptor(\.date)]))
                .map(ExportDhikrRow.init),
            heartCheckins: try context.fetch(FetchDescriptor<HeartCheckin>(sortBy: [SortDescriptor(\.createdAt)]))
                .map(ExportHeartRow.init)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(document)
    }
}

/// The exported shape. `profile` is encoded as `null` when there is none.
struct ExportDocument: Encodable {
    let formatVersion: Int
    let exportedAt: Date
    let profile: ExportProfileRow?
    let lessonProgress: [ExportLessonProgressRow]
    let checkinAttempts: [ExportCheckinRow]
    let reflectionNotes: [ExportReflectionRow]
    let prayerLog: [ExportPrayerRow]
    let dhikr: [ExportDhikrRow]
    let heartCheckins: [ExportHeartRow]

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(formatVersion, forKey: .formatVersion)
        try container.encode(exportedAt, forKey: .exportedAt)
        try container.encode(profile, forKey: .profile)
        try container.encode(lessonProgress, forKey: .lessonProgress)
        try container.encode(checkinAttempts, forKey: .checkinAttempts)
        try container.encode(reflectionNotes, forKey: .reflectionNotes)
        try container.encode(prayerLog, forKey: .prayerLog)
        try container.encode(dhikr, forKey: .dhikr)
        try container.encode(heartCheckins, forKey: .heartCheckins)
    }

    enum CodingKeys: String, CodingKey {
        case formatVersion, exportedAt, profile, lessonProgress, checkinAttempts
        case reflectionNotes, prayerLog, dhikr, heartCheckins
    }
}

/// No latitude or longitude.
struct ExportProfileRow: Encodable {
    let startPoint: String?
    let school: String
    let intention: String?
    let welcomeCompletedAt: Date?
    let tourCompletedAt: Date?
    let locationMode: String
    let placeName: String?
    let timeZoneId: String?
    let calcMethod: Int
    let createdAt: Date

    init(_ model: Profile) {
        startPoint = model.startPoint
        school = model.school
        intention = model.intention
        welcomeCompletedAt = model.welcomeCompletedAt
        tourCompletedAt = model.tourCompletedAt
        locationMode = model.locationMode
        placeName = model.placeName
        timeZoneId = model.timeZoneId
        calcMethod = model.calcMethod
        createdAt = model.createdAt
    }
}

struct ExportLessonProgressRow: Encodable {
    let lessonId: String
    let status: String
    let startedAt: Date?
    let completedAt: Date?
    let lastBlockId: String?
    let contentVersion: String

    init(_ model: LessonProgress) {
        lessonId = model.lessonId
        status = model.status
        startedAt = model.startedAt
        completedAt = model.completedAt
        lastBlockId = model.lastBlockId
        contentVersion = model.contentVersion
    }
}

struct ExportCheckinRow: Encodable {
    let lessonId: String
    let attemptNo: Int
    let score: Int
    let total: Int
    let answers: [Int]
    let createdAt: Date

    init(_ model: CheckinAttempt) {
        lessonId = model.lessonId
        attemptNo = model.attemptNo
        score = model.score
        total = model.total
        answers = model.answers
        createdAt = model.createdAt
    }
}

struct ExportReflectionRow: Encodable {
    let lessonId: String
    let text: String
    let updatedAt: Date

    init(_ model: ReflectionNote) {
        lessonId = model.lessonId
        text = model.text
        updatedAt = model.updatedAt
    }
}

struct ExportPrayerRow: Encodable {
    let date: String
    let prayer: String
    let markedAt: Date

    init(_ model: PrayerLogEntry) {
        date = model.date
        prayer = model.prayer
        markedAt = model.markedAt
    }
}

struct ExportDhikrRow: Encodable {
    let date: String
    let kind: String
    let count: Int

    init(_ model: DhikrLog) {
        date = model.date
        kind = model.kind
        count = model.count
    }
}

struct ExportHeartRow: Encodable {
    let state: String
    let createdAt: Date

    init(_ model: HeartCheckin) {
        state = model.state
        createdAt = model.createdAt
    }
}
