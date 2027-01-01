import SwiftUI
import UsoolContent
import UsoolData
import UsoolDomain
import UsoolUI

/// The Prayer tab (PRD 6.10, frame 07, also lesson 3.7): the place and date, "Prayer" and the Hijri date, with "How to
/// pray"; the five prayers (the next outlined in gold) and the unit-blocks legend; the qiblah and the fast side by
/// side; the times to avoid voluntary prayer; lesson 3.7's own blocks (the checklist); the method footnote; and "Mark
/// this lesson as learned", which completes the lesson and opens its check-in. While the times load the cards are
/// placeholders; days the API has not given are worked out on the phone and say so; with no place yet the tab asks
/// for one.
///
/// Owed: the Arabic prayer names (no reviewed source yet, H-44), so the cards draw none.
struct PrayerTabView: View {
    /// Where the times come from; nil for a user with no place yet.
    struct PrayerSources {
        let settings: PrayerSettings
        let loader: PrayerScheduleLoader
        let placeName: String?
    }

    /// Where the screen's buttons lead; the root wires them to the navigator.
    struct Actions {
        var open: (AppRoute) -> Void
        var setLocation: () -> Void
    }

    private let content: PrayerTabContent
    private let progress: LessonProgressRepository
    private let prayer: PrayerSources?
    private let settings: LessonRenderSettings
    private let now: () -> Date
    private let actions: Actions
    @State private var model: PrayerTabModel
    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        content: PrayerTabContent, model: PrayerTabModel, progress: LessonProgressRepository,
        prayer: PrayerSources?, settings: LessonRenderSettings, now: @escaping () -> Date, actions: Actions
    ) {
        self.content = content
        self.progress = progress
        self.prayer = prayer
        self.settings = settings
        self.now = now
        self.actions = actions
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[7]) {
                if let prayer {
                    times(prayer)
                } else {
                    header(placeDate: nil, hijri: nil)
                    EmptyState(
                        systemImage: "location", title: "\(content.noLocation.title)",
                        message: "\(content.noLocation.message)",
                        action: StateAction(title: "\(content.noLocation.primaryTitle)", perform: actions.setLocation),
                        secondaryAction: StateAction(
                            title: "\(content.noLocation.secondaryTitle)", perform: actions.setLocation
                        )
                    )
                }
                lessonBlocks
                footer
            }
            .padding(.horizontal, UsoolSpace.scale[10])
            .padding(.top, UsoolSpace.scale[6])
            .padding(.bottom, UsoolSpace.scale[8])
        }
        .background(UsoolColor.Surface.canvas.ignoresSafeArea())
        .accessibilityIdentifier("tab.prayer")
        // Keyed on the place, as Today's is, so a place saved while the tab is showing loads its times.
        .task(id: prayer?.settings) {
            await model.reload(progress: progress)
            if let prayer {
                model.show(await prayer.loader.schedule(for: prayer.settings, now: now()))
            }
        }
    }

    // MARK: Header

    private func header(placeDate: String?, hijri: String?) -> some View {
        ScreenHeader(greeting: placeDate, title: content.title, subtitle: hijri) {
            if let walkthrough = model.walkthroughLessonId {
                PillLink(content.howToPray) { actions.open(.lesson(id: walkthrough)) }
            }
        }
    }

    // MARK: Times

    @ViewBuilder private func times(_ prayer: PrayerSources) -> some View {
        let zone = prayer.settings.timeZone
        let date = now()
        if let day = model.day(now: date) {
            header(
                placeDate: content.placeDate(place: prayer.placeName, date: date, in: zone),
                hijri: content.hijri(day.day.hijri)
            )
            VStack(spacing: UsoolSpace.scale[4]) {
                ForEach(day.prayers) { item in
                    PrayerTimeCard(
                        name: content.name(of: item.name), englishName: content.englishName(item.name),
                        arabicName: "", time: content.time(item.time, in: zone),
                        window: content.window(item.name, on: day, in: zone), units: item.units,
                        firstTwoAloud: item.firstTwoAloud, isNext: item.isNext
                    )
                }
            }
            if day.day.source == .device {
                UsoolText(verbatim: content.deviceNote, style: .caption, color: UsoolColor.Text.muted)
                    .accessibilityIdentifier("prayerTab.deviceNote")
            }
            UnitBlocksLegend()
            toolCards(day, prayer: prayer)
            AvoidTimesList(title: content.avoidTitle, items: content.avoid(day.avoid, in: zone))
        } else {
            header(placeDate: content.placeDate(place: prayer.placeName, date: date, in: zone), hijri: nil)
            VStack(spacing: UsoolSpace.scale[4]) {
                ForEach(0..<5, id: \.self) { _ in Skeleton(.card) }
            }
            .accessibilityIdentifier("prayerTab.loading")
        }
    }

    /// The qiblah and the fast, side by side as in the frame, one above the other at accessibility sizes.
    private func toolCards(_ day: PrayerTabDay, prayer: PrayerSources) -> some View {
        let zone = prayer.settings.timeZone
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: UsoolSpace.scale[5]))
            : AnyLayout(HStackLayout(alignment: .top, spacing: UsoolSpace.scale[5]))
        return layout {
            if let from = Qiblah.Coordinate(latitude: prayer.settings.latitude, longitude: prayer.settings.longitude) {
                let bearing = Qiblah.bearing(from: from)
                QiblahMiniCard(
                    bearingDegrees: bearing,
                    direction: CompassPoint(rawValue: Qiblah.compassPoint(forBearing: bearing).rawValue) ?? .north,
                    distanceKm: Qiblah.distanceKm(from: from)
                ) { actions.open(.qiblah) }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            FastingCard(
                title: content.fastingTitle,
                suhurEnds: content.fastingLine("suhurEnds", day.suhurEnds, in: zone),
                iftar: content.fastingLine("iftar", day.iftar, in: zone),
                length: content.length(day.fastLength), note: content.fastingNote
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Lesson 3.7

    /// The lesson's own blocks (the "Before every prayer" checklist), drawn as in any lesson.
    @ViewBuilder private var lessonBlocks: some View {
        if let lesson = model.lesson {
            SharedBlockList(
                blocks: BlockList(presentations: lesson.blocks.map(BlockPresentation.init), settings: settings)
            )
        }
    }

    @ViewBuilder private var footer: some View {
        if let prayer, let day = model.day(now: now()) {
            UsoolText(
                verbatim: content.footnote(method: prayer.settings.method, on: day, in: prayer.settings.timeZone),
                style: .caption, color: UsoolColor.Text.muted
            )
        }
        if !model.isLearned, model.lesson != nil {
            UsoolButton("\(content.markLearned)", variant: .secondary, width: .fill) {
                Task {
                    if let next = await model.markLearned(in: progress, at: now()) { actions.open(next) }
                }
            }
        }
    }
}
