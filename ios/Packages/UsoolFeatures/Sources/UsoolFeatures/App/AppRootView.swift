import SwiftUI
import UsoolData
import UsoolDomain
import UsoolPlatform
import UsoolUI

/// The app's root (ARCHITECTURE §4.4): the Opening is drawn on the first frame while startup runs, then Welcome and
/// the tour on a first launch, else the tabs. The Opening comes back over the same screen after 30 minutes away.
public struct AppRootView: View {
    let startup: AppStartup
    let copy: AppCopy
    @State var root = AppRootModel()
    @State var navigator = AppNavigator()
    @State var session: AppSession?
    @State private var readiness = OpeningReadiness.loading
    @State private var notesUnlock = NotesUnlock()
    @State var biometrics = LiveBiometrics()
    @State private var idleTimer = IdleTimerController()
    /// The compass and the phone's position for the Qiblah screen, made on the main actor once startup has run.
    @State private var compass: (any HeadingProviding)?
    /// Settings' city search: MapKit's, or the UI tests' fixed one.
    @State private var places: (any PlaceSearching)?
    /// The reminders prompt after the first marked prayer (docs/10 §2.2).
    @State var reminderOffer: ReminderOffer?
    /// A link that arrived before the tabs could show it (G3-21).
    @State var pendingLink: URL?
    /// Today's "Use my location" while its explanation shows (docs/10 §2.2).
    @State var locationAsk: SettingsModel?
    @State var location: (any LocationProviding)?
    /// The prayer Today offers to mark after Large steps (PRD 6.8).
    @State private var markOffer: PrayerName?
    @Environment(\.scenePhase) private var scenePhase

    public init(startup: AppStartup, copy: AppCopy) {
        self.startup = startup
        self.copy = copy
    }

    public var body: some View {
        ZStack {
            if let phase = root.phase, let session {
                screen(for: phase, session: session)
            }
            if root.isShowingOpening {
                OpeningView(
                    content: OpeningContent(copy: copy), readiness: readiness,
                    autoAdvance: !startup.options.holdsOpening,
                    onRetry: { Task { await start() } },
                    onFinish: { root.openingFinished(firstLaunch: $0) }
                )
            }
        }
        .task { await start() }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                root.didEnterBackground(at: .now)
                notesUnlock.lock()
            case .active:
                root.didBecomeActive(at: .now)
                if let session { Task { await refreshReminders(session: session) } }
            default: break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            if let session { Task { await refreshReminders(session: session) } }
        }
        .onOpenURL { receive($0) }
        .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
            if let url = activity.webpageURL { receive(url) }
        }
        .onChange(of: linksCanOpen) { followPendingLink() }
    }

    /// Runs on the first frame and again on Try again after a failure (H-43 (a)).
    private func start() async {
        readiness = .loading
        do {
            let opened = try await startup.run()
            navigator.use(opened.content)
            if compass == nil { compass = Self.compass(for: startup.options) }
            if location == nil { location = SettingsExport.location(for: startup.options) }
            if places == nil { places = SettingsExport.places(for: startup.options) }
            session = opened
            readiness = .ready(firstLaunch: opened.isFirstLaunch)
            NotificationTaps.shared.onTap = { showToday() }
            if reminderOffer == nil {
                reminderOffer = ReminderOffer(
                    settings: opened.settings, authorizer: opened.notificationAuthorizer,
                    changed: { await refreshReminders(session: opened) }
                )
            }
            await refreshReminders(session: opened)
        } catch {
            readiness = .failed
        }
    }

    func profile(of session: AppSession) -> ProfileRecord? {
        self.session?.profile ?? session.profile
    }

    func startPoint(of session: AppSession) -> PathProgress.StartPoint? {
        profile(of: session)?.startPoint.flatMap(PathProgress.StartPoint.init(rawValue:))
    }

    func school(of session: AppSession) -> SchoolOfLaw {
        profile(of: session).flatMap { SchoolOfLaw(rawValue: $0.school) } ?? .unsure
    }

    /// The school prayer times follow: the user's, unless Settings' ʿAsr time overrides it.
    func prayerSchool(of session: AppSession) -> SchoolOfLaw {
        AsrTime(stored: session.settings.asrTime).prayerSchool(for: school(of: session))
    }

    @ViewBuilder
    private func tabRoot(_ tab: UsoolTab, session: AppSession) -> some View {
        switch tab {
        case .today:
            TodayView(
                content: TodayContent(copy: copy),
                model: TodayModel(
                    store: session.content, startPoint: startPoint(of: session), school: prayerSchool(of: session)
                ),
                progress: session.progress, dhikr: session.dhikr,
                prayer: profile(of: session).flatMap(PrayerSettings.init(profile:)).map {
                    TodayView.PrayerSources(settings: $0, loader: session.prayerTimes, log: session.prayerLog)
                },
                now: startup.now,
                actions: TodayView.Actions(
                    openLesson: { navigator.open(.lesson(id: $0)) },
                    replayTour: { root.replayTour(startPoint: startPoint(of: session) ?? .new) },
                    openCircle: { navigator.open(.circle) },
                    openSettings: { navigator.open(.settings(section: nil)) },
                    markedPrayer: { Task { await reminderOffer?.prayerMarked() } },
                    setLocation: { navigator.open(.settings(section: .prayerTimes)) },
                    useLocation: { askForLocation(session: session) }
                ),
                offer: markOffer,
                onOfferDone: { markOffer = nil }
            )
            // The view keeps its model in @State, so a school or starting point changed in Settings builds a new one.
            .id("today.\(prayerSchool(of: session)).\(startPoint(of: session).map { "\($0)" } ?? "none")")
        case .path:
            PathView(
                content: PathContent(copy: copy), store: session.content, settings: session.settings,
                progress: session.progress
            ) { navigator.open(.lesson(id: $0)) }
        case .prayer:
            prayerTab(session: session)
                .id("prayer.\(prayerSchool(of: session))")
        case .words:
            wordsTab(session: session)
        case .heart:
            heartTab(session: session)
        default:
            PendingScreen(id: "tab.\(tab.rawValue)")
        }
    }

    @ViewBuilder
    private func destination(_ route: AppRoute, session: AppSession) -> some View {
        if case let .lesson(id) = route, let model = lessonModel(id, session: session) {
            LessonView(
                model: model, content: LessonContent(copy: copy), now: startup.now, biometrics: biometrics,
                idleTimer: idleTimer, currentPrayer: { await prayerNow(session: session) },
                zakat: zakatModel(for: model, session: session),
                onGuideFinished: { Task { await reminderOffer?.guideFinished() } }, onExit: follow
            )
            // The next lesson replaces this one at the same place in the stack; a new identity gives it its own
            // state instead of the replaced lesson's.
            .id(id)
        } else if case let .checkIn(lessonId) = route, let model = CheckinModel(
            lessonId: lessonId, store: session.content, attempts: session.checkins, progress: session.progress,
            startPoint: startPoint(of: session) ?? .new
        ) {
            CheckInView(model: model, content: CheckinContent(copy: copy), now: startup.now, onExit: follow)
            .id(lessonId)
        } else if route == .qiblah, let compass, let location {
            QiblahView(
                content: QiblahContent(copy: copy), permission: QiblahView.Permission(copy: copy),
                model: profile(of: session).flatMap { QiblahPlace(profile: $0) }.map {
                    QiblahModel(place: $0, heading: compass, location: location)
                },
                actions: QiblahView.Actions(
                    back: { navigator.back() }, setLocation: { navigator.open(.settings(section: .prayerTimes)) }
                )
            )
        } else if route == .circle {
            circleView(session: session)
        } else if case let .settings(section) = route, let location, let places {
            settingsView(section: section, session: session, location: location, places: places)
        } else if route == .names, let model = NamesModel(store: session.content) {
            NamesView(model: model, content: NamesContent(copy: copy)) { navigator.back() }
        } else if case let .schoolsCompare(part) = route,
                  let model = SchoolsCompareModel(part: part, store: session.content, school: school(of: session)) {
            SchoolsCompareView(
                model: model, content: SchoolsCompareContent(copy: copy), onBack: { navigator.back() },
                onLink: follow
            )
            .id(part)
        } else {
            PendingScreen(id: "route.\(route)")
        }
    }

    private func follow(_ exit: LessonExit) {
        switch exit {
        case let .push(route): navigator.open(route)
        case let .replace(route): navigator.replaceTop(with: route)
        case let .tab(tab): navigator.select(tab)
        case .back: navigator.back()
        case let .today(offer):
            for tab in UsoolTab.allCases { navigator.setPath([], for: tab) }
            navigator.select(.today)
            markOffer = offer
        }
    }

    private func follow(_ exit: CheckinExit) {
        switch exit {
        case .close: navigator.back()
        case let .lesson(id):
            navigator.back()
            navigator.replaceTop(with: .lesson(id: id))
        case .today:
            navigator.setPath([], for: navigator.selectedTab)
            navigator.select(.today)
        }
    }

    /// The prayer whose time is in progress now, for the "pray now" bridge; nil with no place set.
    private func prayerNow(session: AppSession) async -> PrayerNow? {
        guard let settings = profile(of: session).flatMap(PrayerSettings.init(profile:)) else { return nil }
        let now = startup.now()
        let schedule = await session.prayerTimes.schedule(for: settings, now: now)
        guard let prayer = schedule.inProgress(at: now, school: prayerSchool(of: session)) else { return nil }
        return PrayerNow(name: prayer.name, title: TodayContent(copy: copy).name(of: prayer.name))
    }

    private func lessonModel(_ id: String, session: AppSession) -> LessonModel? {
        LessonModel(
            lessonId: id, store: session.content,
            stores: LessonStores(
                progress: session.progress, notes: session.reflections, reports: session.reports,
                appVersion: session.appVersion
            ),
            preferences: LessonPreferences(
                showArabic: session.settings.showArabic, school: school(of: session),
                notesLockEnabled: session.settings.notesLockEnabled
            ),
            unlock: notesUnlock
        )
    }

    @ViewBuilder
    private func screen(for phase: AppRootModel.Phase, session: AppSession) -> some View {
        switch phase {
        case .welcome:
            WelcomeView(
                content: WelcomeContent(copy: copy), store: session.content,
                model: WelcomeModel(profile: session.profile)
            ) { model in
                Task { await finishWelcome(model, session: session) }
            }
        case let .tour(startPoint):
            TourView(
                content: TourContent(copy: copy), pathContent: PathContent(copy: copy),
                model: TourModel(store: session.content, startPoint: startPoint)
            ) { lessonId in
                Task { await finishTour(openingLesson: lessonId, session: session) }
            }
        case .tabs:
            MainTabsView(navigator: navigator) { tab in
                tabRoot(tab, session: session)
            } destination: { route in
                destination(route, session: session)
            }
            .sheet(isPresented: offeringReminders) { reminderPrompt }
            .sheet(isPresented: askingLocation) { locationPrompt }
        }
    }
}

extension AppRootView {
    /// The phone's compass, or the headings a UI test scripted (`LaunchOptions`).
    private static func compass(for options: LaunchOptions) -> any HeadingProviding {
        if options.hasNoCompass { return ScriptedHeadingProvider(samples: [], isHeadingAvailable: false) }
        guard let headings = options.headings else { return LiveHeadingProvider() }
        return ScriptedHeadingProvider(
            samples: headings.map { HeadingSample(trueHeading: $0, magneticHeading: $0, headingAccuracy: 5) }
        )
    }

    /// Saves Welcome's answers, then opens the tour for the chosen starting point. A failed save still moves on:
    /// the answers stay on screen for this run, and Welcome simply shows again next launch.
    private func finishWelcome(_ model: WelcomeModel, session: AppSession) async {
        let record = model.profile(updating: session.profile, at: startup.now())
        try? await session.profiles.save(record)
        session.settings.pathFilter = model.pathFilter.rawValue
        self.session?.profile = record
        root.welcomeFinished(startPoint: model.startPoint)
    }

    /// Skip, Go to Today or a start lesson: the tour is marked done, Today is selected, and a picked lesson opens.
    private func finishTour(openingLesson lessonId: String?, session: AppSession) async {
        if let profile = self.session?.profile ?? session.profile {
            let record = TourModel.finished(profile, at: startup.now())
            try? await session.profiles.save(record)
            self.session?.profile = record
        }
        navigator.select(.today)
        root.tourFinished()
        if let lessonId { navigator.open(.lesson(id: lessonId)) }
    }

    /// The zakah lesson's nisab and calculator: the currency chosen in Settings, else the region's, else CAD.
    private func zakatModel(for lesson: LessonModel, session: AppSession) -> ZakatModel? {
        guard lesson.lesson.template == .zakat else { return nil }
        return ZakatModel(
            loader: session.nisab, chosenCurrency: session.settings.currency,
            regionCurrency: Locale.current.currency?.identifier
        )
    }

    /// The Prayer tab (lesson 3.7): today's times when a place is set, the checklist, the Qiblah card.
    private func prayerTab(session: AppSession) -> some View {
        PrayerView(
            content: PrayerTabContent(copy: copy),
            model: PrayerTabModel(store: session.content, school: prayerSchool(of: session)),
            progress: session.progress,
            prayer: profile(of: session).flatMap { profile in
                PrayerSettings(profile: profile).map {
                    PrayerView.PrayerSources(
                        settings: $0, loader: session.prayerTimes, placeName: profile.placeName
                    )
                }
            },
            settings: LessonRenderSettings(showArabic: session.settings.showArabic),
            now: startup.now,
            actions: PrayerView.Actions(
                open: { navigator.open($0) },
                setLocation: { navigator.open(.settings(section: .prayerTimes)) }
            )
        )
    }

    /// The Heart tab: the pack's page, the check-in saved for the user only.
    private func heartTab(session: AppSession) -> some View {
        HeartView(
            model: HeartModel(page: session.content.pack.heart, checkins: session.heartCheckins, now: startup.now),
            showArabic: session.settings.showArabic, onLink: followHeart
        )
    }

    /// Circle: Near you is measured from the saved city or position, on the phone; the directory is fetched whole.
    private func circleView(session: AppSession) -> some View {
        CircleView(
            model: CircleModel(
                origin: profile(of: session).flatMap(QiblahPlace.init(profile:))?.coordinate,
                partnerSlug: session.settings.partnerSlug, loader: session.directory, now: startup.now
            ),
            content: CircleContent(copy: copy),
            actions: CircleView.Actions(
                back: { navigator.back() }, chooseCity: { navigator.open(.settings(section: .prayerTimes)) }
            )
        )
    }

    /// The Heart's link: a lesson opens on the Heart tab's stack.
    private func followHeart(_ link: LessonLink) {
        if case let .lesson(id) = link { navigator.open(.lesson(id: id)) }
    }

    /// The Words tab, landing on the word a lesson's link asked for.
    @ViewBuilder
    private func wordsTab(session: AppSession) -> some View {
        if let model = WordsModel(store: session.content) {
            WordsView(
                model: model, content: WordsContent(copy: copy), focus: navigator.wordFocus,
                onFocusHandled: { navigator.consumeWordFocus() }, openNames: { navigator.open(.names) }
            )
        } else {
            PendingScreen(id: "tab.words")
        }
    }

    /// A link at the foot of Schools compared: the other part on top, or the Path at its top.
    private func follow(_ link: LessonLink) {
        switch link {
        case let .schoolsCompare(part): navigator.open(.schoolsCompare(part: part))
        case .path:
            navigator.setPath([], for: .path)
            navigator.select(.path)
        case .circle: navigator.open(.circle)
        case .lesson, .checkIn, .heart, .names, .prayer, .unknown:
            break
        }
    }
}
