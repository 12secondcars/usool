import Foundation

/// The catalog's pages split into shards, in catalog order, so the audit can run as many small test classes that
/// parallel workers share out. This list is static to save the ~140 s a size run spent reading the catalog list
/// by scrolling it. `CatalogListTests` reads the live catalog from the app and fails when it differs from this
/// list, and `CatalogAuditShardTests` fails when a page is in no shard or in two.
///
/// A new component page is added to the end of the shard whose class it belongs after, in catalog order.
enum CatalogAuditShards {
    static let shards: [[String]] = [
        [
            "UsoolText", "ArabicText", "UsoolButton", "IconButton", "Card", "Tag", "ProgressBar",
        ],
        [
            "UsoolTabBar", "ScreenHeader", "LessonHeader", "LessonTopBar", "UsoolDivider", "DataTable",
            "ReflectCard",
        ],
        [
            "SchoolDiffCard", "SchoolFooter", "PhraseBlock", "QuranBlock", "QuoteBlock", "StepCard",
            "ChecklistCard",
        ],
        [
            "Callout", "KeyPoints", "WordLinks", "NextLessonButton", "SectionHeading", "PrayerStep",
            "PrayerStructureTable",
        ],
        [
            "ImamCard", "NisabCard", "ZakatCalculator", "RecipientGrid", "SegmentedProgress", "Chip",
            "OptionCard",
        ],
        [
            "TextArea", "ContinueCard", "DimensionCard", "ArabicTermCard", "DhikrCounter", "LessonCompleteToast",
            "PrayerTick", "NextPrayerCard",
        ],
        [
            "UnitBlocks", "PrayerTimeCard", "FastingCard", "AvoidTimesList", "QiblahDial", "QiblahStats",
            "QiblahMiniCard",
        ],
        [
            "ManualDial", "WordSetHeader", "WordCard", "NamesEntryCard", "NameCard", "VirtueCard", "ViceCard",
        ],
        [
            "HeartStateCard", "EmptyState", "ErrorInline", "OfflineBanner", "Skeleton", "MentorCard",
            "NearYouList",
        ],
        [
            "Toast", "ConfirmSheet", "PermissionPrompt", "ReportIssueSheet", "PlacePicker", "NotesLockGate",
        ],
        [
            "SplashDedication", "LessonRow", "StageAccordion", "SchoolFilter", "SegmentedFilter",
            "SettingsList",
        ],
        [
            "AnswerOption", "QuizQuestion", "ResultCard", "WelcomeStep", "TourStartList", "TourOverlay",
        ],
    ]

    /// Every page in a shard, in order.
    static var allPages: [String] { shards.flatMap { $0 } }

    /// The pages that are in no shard, and the pages that are in more than one, for a catalog read as `catalog`.
    static func problems(catalog: [String], shards: [[String]]) -> [String] {
        let listed = shards.flatMap { $0 }
        var messages: [String] = []
        let missing = catalog.filter { !listed.contains($0) }
        if !missing.isEmpty { messages.append("pages in the catalog but in no shard: \(missing)") }
        let unknown = listed.filter { !catalog.contains($0) }
        if !unknown.isEmpty { messages.append("pages in a shard but not in the catalog: \(unknown)") }
        let twice = Set(listed.filter { page in listed.filter { $0 == page }.count > 1 })
        if !twice.isEmpty { messages.append("pages in more than one shard: \(twice.sorted())") }
        return messages
    }

    /// The pages that carry an approval: a known false positive or an exact exception.
    static var pagesWithApprovals: Set<String> {
        Set(CatalogAuditApprovals.knownFalsePositives.keys.map(\.page))
            .union(CatalogAuditApprovals.exactExceptions.keys.map(\.page))
    }
}
