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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[12]) {
                content
            }
            .padding(UsoolSpace.scale[10])
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // iOS 26 softens content under the bar; the opaque bar above makes the effect redundant, and it lowers the
        // measured contrast of whatever sits first on the page.
        .scrollEdgeEffectHidden(true, for: .top)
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
        }
    }
}

#Preview("Catalog") {
    ComponentCatalog()
}
#endif
