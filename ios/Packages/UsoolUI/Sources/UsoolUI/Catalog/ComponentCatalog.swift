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
        case arabicTermCard = "ArabicTermCard"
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
                AuditSectionsPage(pageIdentifier: pageIdentifier) { content }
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
                .accessibilityIdentifier(pageIdentifier)
            }
        }
        .background(UsoolColor.Surface.canvas)
        .navigationTitle(Text(verbatim: page.rawValue))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(UsoolColor.Surface.canvas, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
    }

    /// Set on the scrolling content, not on the whole page: on the audit page an identifier on the whole page
    /// replaces the ones on its control row and buttons.
    private var pageIdentifier: String { "catalogPage.\(page.rawValue)" }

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
        case .arabicTermCard: ArabicTermCardCatalogPage()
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

#Preview("Catalog") {
    ComponentCatalog()
}
#endif
