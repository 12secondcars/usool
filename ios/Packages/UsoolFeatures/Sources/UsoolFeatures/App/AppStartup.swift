import Foundation
import os
import SwiftData
import UsoolAPI
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolPlatform

/// What the app holds once startup is done: the content index, the store and the profile read at launch.
public struct AppSession: Sendable {
    public let content: ContentStore
    public let container: ModelContainer
    public let profiles: ProfileRepository
    public var profile: ProfileRecord?
    public let progress: LessonProgressRepository
    /// The private Reflect notes, one per lesson.
    public let reflections: ReflectionRepository
    /// Every finished check-in attempt, with its answers.
    public let checkins: CheckinRepository
    /// The Heart tab's check-ins (PRD 6.15), kept for the user only.
    public let heartCheckins: HeartCheckinRepository
    public let settings: SettingsRepository
    /// The day's remembrance total, keyed by the local day of `clock`.
    public let dhikr: DhikrRepository
    /// Today's prayer ticks, keyed by the local day of `clock`.
    public let prayerLog: PrayerLogRepository
    /// The shared 30-day schedule (cache, API, device).
    let prayerTimes: PrayerScheduleLoader
    /// "Report an issue": the API, or a sender that always fails when the build names no server.
    let reports: any ContentReportSender
    /// Today's nisab for the zakah lesson: the API behind its cache, the UI tests' fixed values, or none.
    let nisab: any NisabLoading
    /// Circle's verified partners: the API behind its cache, the UI tests' fixed ones, or none.
    let directory: any DirectoryLoading
    /// The app's version, sent with a content report.
    let appVersion: String
    /// The one scheduler for prayer reminders, so refreshes run one at a time (G3-20).
    let notifications: NotificationScheduler
    /// The notification permission: the system's, or the UI tests' fixed answer.
    let notificationAuthorizer: any NotificationAuthorizing

    /// - Parameters:
    ///   - remote: the API's prayer times; nil when the build names no server, so times are the device's.
    ///   - api: the API client for content reports and the nisab; nil when the build names no server.
    ///   - scriptedNisab: fixed nisab values (UI tests), used in place of the API's.
    ///   - scriptedDirectory: a fixed directory (UI tests), used in place of the API's.
    public init(
        content: ContentStore, container: ModelContainer, profiles: ProfileRepository, profile: ProfileRecord?,
        settings: SettingsRepository, clock: LocalClock = .live, remote: (any PrayerTimesRemote)? = nil,
        api: UsoolAPIClient? = nil, scriptedNisab: LaunchOptions.Nisab? = nil,
        scriptedDirectory: LaunchOptions.Directory? = nil, appVersion: String = "0",
        notificationCenter: any NotificationCenterProtocol = LiveNotificationCenter(),
        notificationAuthorizer: any NotificationAuthorizing = LiveNotificationAuthorizer()
    ) {
        self.content = content
        self.container = container
        self.profiles = profiles
        self.profile = profile
        progress = LessonProgressRepository(container: container)
        reflections = ReflectionRepository(container: container)
        checkins = CheckinRepository(container: container)
        heartCheckins = HeartCheckinRepository(container: container)
        self.settings = settings
        dhikr = DhikrRepository(container: container, clock: clock)
        prayerLog = PrayerLogRepository(container: container, clock: clock)
        prayerTimes = PrayerScheduleLoader(
            repository: PrayerTimesRepository(
                container: container, remote: remote ?? UnavailablePrayerTimesRemote(), clock: clock
            ),
            device: AdhanDeviceCalculator()
        )
        reports = api.map { APIContentReports(client: $0) as any ContentReportSender } ?? UnavailableContentReports()
        if let scriptedNisab {
            nisab = ScriptedNisab(gold: scriptedNisab.gold, silver: scriptedNisab.silver, updated: clock.now())
        } else if let api {
            nisab = APINisabLoader(client: api, cache: RemoteCacheRepository(container: container, clock: clock))
        } else {
            nisab = UnavailableNisab()
        }
        directory = Self.directory(scripted: scriptedDirectory, api: api, container: container, clock: clock)
        self.appVersion = appVersion
        notifications = NotificationScheduler(center: notificationCenter)
        self.notificationAuthorizer = notificationAuthorizer
    }

    private static func directory(
        scripted: LaunchOptions.Directory?, api: UsoolAPIClient?, container: ModelContainer, clock: LocalClock
    ) -> any DirectoryLoading {
        switch (scripted, api) {
        case (.near, _): ScriptedDirectory(partners: DirectoryPartner.uiTestPartners)
        case (.none?, _): ScriptedDirectory(partners: [])
        case let (nil, api?):
            APIDirectoryLoader(client: api, cache: RemoteCacheRepository(container: container, clock: clock))
        case (nil, nil): UnavailableDirectory()
        }
    }

    /// No profile, or one that has not finished Welcome.
    public var isFirstLaunch: Bool { profile?.welcomeCompletedAt == nil }
}

/// The startup work the Opening waits for (ARCHITECTURE §4.4 steps 1 to 3): open the store, load and verify the
/// content pack, read the profile. Prayer times (steps 3 and 4) and notifications (step 5) join with Today.
public struct AppStartup: Sendable {
    let options: LaunchOptions
    let contentFiles: @Sendable () throws -> ContentPackFiles
    let appVersion: String
    let now: @Sendable () -> Date

    public init(
        options: LaunchOptions,
        contentFiles: @escaping @Sendable () throws -> ContentPackFiles,
        appVersion: String,
        now: @escaping @Sendable () -> Date
    ) {
        self.options = options
        self.contentFiles = contentFiles
        self.appVersion = appVersion
        self.now = now
    }

    /// The bundled pack, the app's version and the clock (fixed when the UI tests ask for it).
    public static func live(options: LaunchOptions, bundle: Bundle = .main) -> AppStartup {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        let fixed = options.fixedNow
        let failFirst = OneShot(armed: options.failsFirstStartup)
        return AppStartup(
            options: options,
            contentFiles: {
                if failFirst.fire() { throw StartupError.simulatedFailure }
                return try ContentLoader.bundledFiles(in: .main)
            },
            appVersion: version,
            now: { fixed ?? Date() }
        )
    }

    public func run() async throws -> AppSession {
        async let content = loadContent()
        let container = try openStore()
        let profiles = ProfileRepository(container: container)
        if let seed = Self.effectiveSeed(for: options) {
            try await profiles.save(Self.profile(for: seed, at: now()))
        }
        let profile = await profiles.profile()
        return AppSession(
            content: try await content, container: container, profiles: profiles, profile: profile,
            settings: SettingsRepository(defaults: settingsDefaults()),
            clock: LocalClock(now: now, calendar: .current, timeZone: .current),
            remote: Self.apiRemote(storeInMemory: options.storeInMemory),
            api: Self.apiClient(storeInMemory: options.storeInMemory), scriptedNisab: options.nisab,
            scriptedDirectory: options.directory,
            appVersion: appVersion,
            notificationCenter: options.notifications == nil ? LiveNotificationCenter() : RecordingNotificationCenter(),
            notificationAuthorizer: options.notifications.map {
                ScriptedNotificationAuthorizer(current: $0.authorization) as any NotificationAuthorizing
            } ?? LiveNotificationAuthorizer()
        )
    }

    /// The API's prayer times when the build names a server (`UsoolAPIBaseURL` in Info.plist). A throwaway store (UI
    /// tests) never uses the network, so its times are the device's and the same on every run.
    static func apiRemote(storeInMemory: Bool, bundle: Bundle = .main) -> (any PrayerTimesRemote)? {
        apiClient(storeInMemory: storeInMemory, bundle: bundle).map(APIPrayerTimesRemote.init)
    }

    /// The API client when the build names a server and the store is a real one; nil otherwise.
    static func apiClient(storeInMemory: Bool, bundle: Bundle = .main) -> UsoolAPIClient? {
        guard !storeInMemory,
              let text = bundle.object(forInfoDictionaryKey: "UsoolAPIBaseURL") as? String, !text.isEmpty,
              let url = URL(string: text)
        else { return nil }
        return UsoolAPIClient(baseURL: url)
    }

    /// A seed only goes into a throwaway store, never into someone's real data.
    static func effectiveSeed(for options: LaunchOptions) -> LaunchOptions.Seed? {
        options.storeInMemory ? options.seed : nil
    }

    private func loadContent() throws -> ContentStore {
        try ContentLoader.load(bundled: contentFiles(), appVersion: appVersion).store
    }

    /// A throwaway store gets throwaway settings too, so a test run never touches someone's choices.
    private func settingsDefaults() -> UserDefaults {
        guard options.storeInMemory else { return .standard }
        return UserDefaults(suiteName: "usool.in-memory.\(UUID().uuidString)") ?? .standard
    }

    private func openStore() throws -> ModelContainer {
        if options.storeInMemory {
            return try UsoolModelContainer.inMemory()
        }
        return try UsoolStoreOpener.open(at: UsoolModelContainer.defaultStoreURL()).container
    }

    /// A user who has finished Welcome and the tour with the defaults, with no place yet or with Toronto chosen.
    private static func profile(for seed: LaunchOptions.Seed, at date: Date) -> ProfileRecord {
        switch seed {
        case .returning:
            ProfileRecord(
                startPoint: PathProgress.StartPoint.new.rawValue, school: "unsure", welcomeCompletedAt: date,
                tourCompletedAt: date, locationMode: "none", createdAt: date
            )
        case .returningToronto:
            // A chosen city at the 2 dp the API is sent, never a device location.
            ProfileRecord(
                startPoint: PathProgress.StartPoint.new.rawValue, school: "unsure", welcomeCompletedAt: date,
                tourCompletedAt: date, locationMode: "city", placeName: "Toronto", latitude: 43.65, longitude: -79.38,
                timeZoneId: "America/Toronto", calcMethod: PrayerCalculationMethod.isna.rawValue, createdAt: date
            )
        }
    }
}

enum StartupError: Error {
    /// `-usool-fail-first-startup` (debug builds and UI tests only).
    case simulatedFailure
}

/// True the first time `fire()` is called when armed, false ever after.
final class OneShot: Sendable {
    private let state: OSAllocatedUnfairLock<Bool>

    init(armed: Bool) {
        state = OSAllocatedUnfairLock(initialState: armed)
    }

    func fire() -> Bool {
        state.withLock { armed in
            defer { armed = false }
            return armed
        }
    }
}
