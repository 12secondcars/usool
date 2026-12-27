#if DEBUG
import SwiftUI
import UsoolDesign

/// Debug-only catalog of every UsoolUI component and variant. The app shows it when launched with
/// `-componentCatalog`; `CatalogAuditTests` opens each page and runs `performAccessibilityAudit()`.
/// Not compiled into release builds.
public struct ComponentCatalog: View {
    enum Page: String, CaseIterable, Identifiable, Hashable {
        case usoolText = "UsoolText"
        case arabicText = "ArabicText"
        case usoolButton = "UsoolButton"
        case iconButton = "IconButton"
        case card = "Card"
        case tag = "Tag"
        case progressBar = "ProgressBar"
        case usoolTabBar = "UsoolTabBar"
        case screenHeader = "ScreenHeader"
        case lessonHeader = "LessonHeader"
        case lessonTopBar = "LessonTopBar"
        case usoolDivider = "UsoolDivider"
        case dataTable = "DataTable"
        case reflectCard = "ReflectCard"
        case schoolDiffCard = "SchoolDiffCard"
        case schoolFooter = "SchoolFooter"
        case phraseBlock = "PhraseBlock"
        case quranBlock = "QuranBlock"
        case quoteBlock = "QuoteBlock"
        case stepCard = "StepCard"
        case checklistCard = "ChecklistCard"
        case callout = "Callout"
        case keyPoints = "KeyPoints"
        case wordLinks = "WordLinks"
        case nextLessonButton = "NextLessonButton"
        case sectionHeading = "SectionHeading"
        case prayerStep = "PrayerStep"
        case prayerStructureTable = "PrayerStructureTable"
        case imamCard = "ImamCard"
        case nisabCard = "NisabCard"
        case zakatCalculator = "ZakatCalculator"
        case recipientGrid = "RecipientGrid"
        case segmentedProgress = "SegmentedProgress"
        case chip = "Chip"
        case optionCard = "OptionCard"
        case textArea = "TextArea"
        case continueCard = "ContinueCard"
        case dimensionCard = "DimensionCard"
        case dhikrCounter = "DhikrCounter"
        case lessonCompleteToast = "LessonCompleteToast"
        case prayerTick = "PrayerTick"
        case nextPrayerCard = "NextPrayerCard"
        case unitBlocks = "UnitBlocks"
        case prayerTimeCard = "PrayerTimeCard"
        case fastingCard = "FastingCard"
        case avoidTimesList = "AvoidTimesList"
        case qiblahDial = "QiblahDial"
        case qiblahStats = "QiblahStats"
        case qiblahMiniCard = "QiblahMiniCard"
        case manualDial = "ManualDial"
        case wordSetHeader = "WordSetHeader"
        case wordCard = "WordCard"
        case namesEntryCard = "NamesEntryCard"
        case nameCard = "NameCard"
        case virtueCard = "VirtueCard"
        case viceCard = "ViceCard"
        case heartStateCard = "HeartStateCard"
        case emptyState = "EmptyState"
        case errorInline = "ErrorInline"
        case offlineBanner = "OfflineBanner"
        case skeleton = "Skeleton"
        case mentorCard = "MentorCard"
        case nearYouList = "NearYouList"
        case toast = "Toast"
        case confirmSheet = "ConfirmSheet"
        case permissionPrompt = "PermissionPrompt"
        case reportIssueSheet = "ReportIssueSheet"
        case placePicker = "PlacePicker"
        case notesLockGate = "NotesLockGate"
        case splashDedication = "SplashDedication"
        case lessonRow = "LessonRow"
        case stageAccordion = "StageAccordion"
        case schoolFilter = "SchoolFilter"
        case segmentedFilter = "SegmentedFilter"
        case settingsList = "SettingsList"
        case answerOption = "AnswerOption"
        case quizQuestion = "QuizQuestion"
        case resultCard = "ResultCard"
        case welcomeStep = "WelcomeStep"
        case tourStartList = "TourStartList"
        case tourOverlay = "TourOverlay"

        var id: String { rawValue }
    }

    public init() {}

    public var body: some View {
        NavigationStack {
            List(Page.allCases) { page in
                NavigationLink(value: page) {
                    UsoolText(verbatim: page.rawValue, style: .body, weight: .semibold)
                }
                .accessibilityIdentifier("catalog.\(page.rawValue)")
            }
            .navigationTitle(Text(verbatim: "Components"))
            .navigationDestination(for: Page.self) { page in
                CatalogPageView(page: page)
            }
            .scrollContentBackground(.hidden)
            .background(UsoolColor.Surface.canvas)
        }
        .accessibilityIdentifier("componentCatalog")
    }
}

private struct CatalogPageView: View {
    let page: ComponentCatalog.Page
    /// The audit test launches with `-catalogAuditLayout`. Every other use of the catalog (the UI tests that tap
    /// components, a person browsing it) gets the plain scrolling page.
    private let auditLayout = ProcessInfo.processInfo.arguments.contains("-catalogAuditLayout")

    var body: some View {
        Group {
            if auditLayout {
                AuditSectionsPage { content }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[12]) {
                        content
                    }
                    .padding(UsoolSpace.scale[10])
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                // iOS 26 softens content under the bar; the opaque bar above makes the effect redundant, and it
                // lowers the measured contrast of whatever sits first on the page.
                .scrollEdgeEffectHidden(true, for: .top)
            }
        }
        .background(UsoolColor.Surface.canvas)
        .navigationTitle(Text(verbatim: page.rawValue))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UsoolColor.Surface.canvas, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .accessibilityIdentifier("catalogPage.\(page.rawValue)")
    }

    @ViewBuilder private var content: some View {
        switch page {
        case .usoolText: TextCatalogPage()
        case .arabicText: ArabicCatalogPage()
        case .usoolButton: ButtonCatalogPage()
        case .iconButton: IconButtonCatalogPage()
        case .card: CardCatalogPage()
        case .tag: TagCatalogPage()
        case .progressBar: ProgressCatalogPage()
        case .usoolTabBar: TabBarCatalogPage()
        case .screenHeader: ScreenHeaderCatalogPage()
        case .lessonHeader: LessonHeaderCatalogPage()
        case .lessonTopBar: LessonTopBarCatalogPage()
        case .usoolDivider: UsoolDividerCatalogPage()
        case .dataTable: DataTableCatalogPage()
        case .reflectCard: ReflectCardCatalogPage()
        case .schoolDiffCard: SchoolDiffCardCatalogPage()
        case .schoolFooter: SchoolFooterCatalogPage()
        case .phraseBlock: PhraseBlockCatalogPage()
        case .quranBlock: QuranBlockCatalogPage()
        case .quoteBlock: QuoteBlockCatalogPage()
        case .stepCard: StepCardCatalogPage()
        case .checklistCard: ChecklistCardCatalogPage()
        case .callout: CalloutCatalogPage()
        case .keyPoints: KeyPointsCatalogPage()
        case .wordLinks: WordLinksCatalogPage()
        case .nextLessonButton: NextLessonButtonCatalogPage()
        case .sectionHeading: SectionHeadingCatalogPage()
        case .prayerStep: PrayerStepCatalogPage()
        case .prayerStructureTable: PrayerStructureTableCatalogPage()
        case .imamCard: ImamCardCatalogPage()
        case .nisabCard: NisabCardCatalogPage()
        case .zakatCalculator: ZakatCalculatorCatalogPage()
        case .recipientGrid: RecipientGridCatalogPage()
        case .segmentedProgress: SegmentedProgressCatalogPage()
        case .chip: ChipCatalogPage()
        case .optionCard: OptionCardCatalogPage()
        case .textArea: TextAreaCatalogPage()
        case .continueCard: ContinueCardCatalogPage()
        case .dimensionCard: DimensionCardCatalogPage()
        case .dhikrCounter: DhikrCounterCatalogPage()
        case .lessonCompleteToast: LessonCompleteToastCatalogPage()
        case .prayerTick: PrayerTickCatalogPage()
        case .nextPrayerCard: NextPrayerCardCatalogPage()
        case .unitBlocks: UnitBlocksCatalogPage()
        case .prayerTimeCard: PrayerTimeCardCatalogPage()
        case .fastingCard: FastingCardCatalogPage()
        case .avoidTimesList: AvoidTimesListCatalogPage()
        case .qiblahDial: QiblahDialCatalogPage()
        case .qiblahStats: QiblahStatsCatalogPage()
        case .qiblahMiniCard: QiblahMiniCardCatalogPage()
        case .manualDial: ManualDialCatalogPage()
        case .wordSetHeader: WordSetHeaderCatalogPage()
        case .wordCard: WordCardCatalogPage()
        case .namesEntryCard: NamesEntryCardCatalogPage()
        case .nameCard: NameCardCatalogPage()
        case .virtueCard: VirtueCardCatalogPage()
        case .viceCard: ViceCardCatalogPage()
        case .heartStateCard: HeartStateCardCatalogPage()
        case .emptyState: EmptyStateCatalogPage()
        case .errorInline: ErrorInlineCatalogPage()
        case .offlineBanner: OfflineBannerCatalogPage()
        case .skeleton: SkeletonCatalogPage()
        case .mentorCard: MentorCardCatalogPage()
        case .nearYouList: NearYouListCatalogPage()
        case .toast: ToastCatalogPage()
        case .confirmSheet: ConfirmSheetCatalogPage()
        case .permissionPrompt: PermissionPromptCatalogPage()
        case .reportIssueSheet: ReportIssueSheetCatalogPage()
        case .placePicker: PlacePickerCatalogPage()
        case .notesLockGate: NotesLockGateCatalogPage()
        case .splashDedication: SplashDedicationCatalogPage()
        case .lessonRow: LessonRowCatalogPage()
        case .stageAccordion: StageAccordionCatalogPage()
        case .schoolFilter: SchoolFilterCatalogPage()
        case .segmentedFilter: SegmentedFilterCatalogPage()
        case .settingsList: SettingsListCatalogPage()
        case .answerOption: AnswerOptionCatalogPage()
        case .quizQuestion: QuizQuestionCatalogPage()
        case .resultCard: ResultCardCatalogPage()
        case .welcomeStep: WelcomeStepCatalogPage()
        case .tourStartList: TourStartListCatalogPage()
        case .tourOverlay: TourOverlayCatalogPage()
        }
    }
}

/// The catalog page as `CatalogAuditTests` audits it. `performAccessibilityAudit` scrolls a scroll view itself when
/// it wants an element that is partly hidden, then samples the screenshot at the old position, and it measures an
/// element under the navigation bar against the bar's pixels. That made the contrast and clipping findings differ
/// from run to run (frames before and after the audit differed by 10 to 236 pt). So here:
/// - the page cannot be scrolled by a gesture or by the audit; only the toolbar's Next section button moves it,
///   with a jump (no animation, no inertia) to the top of the next section;
/// - the scroll view's frame starts below the navigation bar, so the top of the visible area is the bar's edge;
/// - one blank screen separates the sections, so a section scrolled to the top stands alone, with nothing half
///   under the bar or half off the bottom edge;
/// - every section stays in the accessibility tree the whole time. Nothing is lazy and nothing is hidden from it
///   except the blank spacers.
private struct AuditSectionsPage<Content: View>: View {
    @ViewBuilder let content: Content
    @State private var section = 0
    @State private var sectionCount = 0

    var body: some View {
        VStack(spacing: 0) {
            // A thin row above the scroll view keeps the scroll view's frame below the navigation bar.
            Color.clear.frame(height: 1).accessibilityHidden(true)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[12]) {
                        sections
                        // Room to bring the last section to the top of the visible area.
                        Color.clear
                            .containerRelativeFrame(.vertical)
                            .accessibilityHidden(true)
                    }
                    .padding(UsoolSpace.scale[10])
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollEdgeEffectHidden(true, for: .top)
                .scrollDisabled(true)
                .toolbar {
                    ToolbarItem(placement: .primaryAction) { nextSectionButton(proxy) }
                }
            }
        }
    }

    /// Every catalog section is a direct child of the page, so each gets an anchor the Next section button scrolls
    /// to.
    private var sections: some View {
        Group(subviews: content) { subviews in
            ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                subview
                    // Breathing room above the section: an element flush with the top edge of the visible area
                    // is measured against the bar's edge pixels as well, and fails contrast on them.
                    .padding(.top, UsoolSpace.scale[11])
                    // The audit test reads this container's frame to prove the whole section is on screen
                    // before it audits it. Numbered from 1, as the Next section button counts.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("catalogSection.\(index + 1)")
                    .id(index)
                    .onAppear { sectionCount = subviews.count }
                if index < subviews.count - 1 {
                    Color.clear
                        .containerRelativeFrame(.vertical)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private func nextSectionButton(_ proxy: ScrollViewProxy) -> some View {
        Button {
            guard sectionCount > 0 else { return }
            section = min(section + 1, sectionCount - 1)
            withAnimation(nil) { proxy.scrollTo(section, anchor: .top) }
        } label: {
            Image(systemName: "arrow.down.to.line")
        }
        .accessibilityLabel(Text(verbatim: "Next section"))
        .accessibilityValue(Text(verbatim: "Section \(section + 1) of \(sectionCount)"))
        .accessibilityIdentifier("catalogNextSection")
    }
}

#Preview("Catalog") {
    ComponentCatalog()
}
#endif
