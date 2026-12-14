# UsoolText call sites and their line height (G2-26b, rule B)

Rule B: a label keeps the font's own line (`.natural`, the default); text the frame declares a `line-height` for (on the element itself or on an ancestor it inherits from) gets the table's (`.declared`). The oracle is the prototype frame; "declared" means an inline `line-height` on the element or an ancestor. `RichText` and `SchoolFooter` are always declared (every frame declares a line height for their prose), and the lesson renderer's prose goes through `RichText`, so UsoolFeatures has no `.declared` `UsoolText` site of its own.

Frame lines are in `prototype/*.dc.html`. 102 `UsoolText(` call sites: 22 `.declared`, 80 `.natural`.

## Opted in to `lineHeight: .declared` (22)

| Site | Draws | Frame checked | Declared? | Line height |
|---|---|---|---|---|
| Blocks/PhraseBlock.swift:35 | transliteration (italic) | Wudu.dc.html:116 `<p>` 13.5px, line-height 1.55 | declared | declared |
| Blocks/PhraseBlock.swift:40 | English translation | Wudu.dc.html:117 `<p>` 13.5px, line-height 1.55 | declared | declared |
| Blocks/QuoteBlock.swift:17 | quote text | Quran1.dc.html:36 `<span>` 15px, line-height 1.55 | declared | declared |
| Blocks/ChecklistCard.swift:24 | list marker (bullet or number) | Wudu.dc.html:~128 `<ul>`/`<ol>` 13.5px, line-height 1.5, the `li` marker inherits it | declared (inherited) | declared |
| Learning/ReflectCard.swift:80 | reflect prompt | Belief1.dc.html:62 `<p>` 14px, line-height 1.5 (Wudu.dc.html:172 1.6) | declared | declared |
| Schools/SchoolDiffCard.swift:93 | ruling row text | Wudu.dc.html:135 `<span>` 13.5px, line-height 1.5 | declared | declared |
| Navigation/LessonHeader.swift:51 | lesson title (h1) | Wudu.dc.html:33 `<h1>` 28px, line-height 1.15 | declared | declared |
| Prayer/PrayerStructureTable.swift:62 | column header | PrayerMore.dc.html:37 `<table>` line-height 1.4, `th` inherits | declared (inherited) | declared |
| Prayer/PrayerStructureTable.swift:70 | cell | PrayerMore.dc.html:37 `<table>` line-height 1.4 | declared (inherited) | declared |
| Prayer/PrayerStructureTable.swift:110 | stacked layout, prayer name | same table, AX layout has no frame; follows the cell | declared (nearest) | declared |
| Prayer/PrayerStructureTable.swift:114 | stacked layout, column name | same, follows the header | declared (nearest) | declared |
| Prayer/PrayerStructureTable.swift:119 | stacked layout, value | same, follows the cell | declared (nearest) | declared |
| Prayer/PrayerStructureTable.swift:138 | note under the table | PrayerMore.dc.html:40 `<p>` 12.5px, line-height 1.5 | declared | declared |
| Content/DataTable.swift:35 | cell | Life2.dc.html:48 `<table>` 13px, line-height 1.45 (Life3 1.45, Year1:39 1.4) | declared (inherited) | declared |
| Content/DataTable.swift:46 | column header | same `<table>`, `th` inherits | declared (inherited) | declared |
| Content/DataTable.swift:75 | stacked layout, first column | AX layout has no frame; follows the cell | declared (nearest) | declared |
| Content/DataTable.swift:80 | stacked layout, column name | follows the header | declared (nearest) | declared |
| Content/DataTable.swift:85 | stacked layout, value | follows the cell | declared (nearest) | declared |
| Tools/ZakatCalculator.swift:196 | input error message | no frame (new state); nearest is the result note, Zakat.dc.html:62 12.5px, 1.45 | declared (nearest) | declared |
| Tools/ZakatCalculator.swift:214 | result note | Zakat.dc.html:62 `<span>` 12.5px, line-height 1.45 | declared | declared |
| Tools/ZakatCalculator.swift:231 | field hint | Zakat.dc.html:57 `<span>` 12.5px, line-height 1.45 | declared | declared |
| Prayer/PrayerStep.swift:144 | step title | Prayer.dc.html:44 `<h2>` 19px/800, line-height 1.2 (the other eleven step titles in the frame declare it too; the table's `titleS` is 1.25, the pitch differs by 0.95 px at 19 px) | declared | declared |

Note for the reviewer: the frames' table header cells (`th`, 12px) inherit `line-height` from the `<table>`, so they count as declared. They are label-like; if you would rather keep them natural, it is a one-word change at `PrayerStructureTable.swift:62`, `DataTable.swift:46` and the two stacked column names. `Worship8.dc.html:42` and `Worship12.dc.html:41` are simple three-column tables with no `line-height` on the table (CSS `normal`); the Life and Year tables, which `DataTable` is built from, declare one.

## Left `lineHeight: .natural` (80)

| Site | Draws | Frame checked | Declared? |
|---|---|---|---|
| Blocks/ChecklistCard.swift:58 | card title "Before you start" | Wudu.dc.html:36 `<span>` 14px/800 | normal |
| Blocks/StepCard.swift:43 | number badge | Wudu.dc.html:~40 `<span>` 15px/800 in a 36px circle | normal |
| Blocks/StepCard.swift:57 | compact step title | Wudu.dc.html:~42 `<span>` 18px/800 (nearest: detailed title) | normal |
| Blocks/StepCard.swift:66 | step title | Wudu.dc.html:~42 `<span>` 18px/800 | normal |
| Blocks/StepCard.swift:68 | count "3 times" | Wudu.dc.html:~42 `<span>` 12.5px/700 | normal |
| Blocks/PhraseBlock.swift:113 | source line | Wudu.dc.html:119 `<span>` 12px/600 | normal |
| Blocks/QuoteBlock.swift:18 | reference | Quran1.dc.html:36 `<span>` 12px/700 | normal |
| Blocks/QuranBlock.swift:60 | reference | Quran3.dc.html:39 `<span>` 12px/700 (chapter kicker) | normal |
| Prayer/PrayerStep.swift:143 | label (kicker-like) | Prayer.dc.html:43 `<span>` 12px/700, no line-height on it or its parent | normal |
| Tools/RecipientGrid.swift:23 | heading "Who can receive it" | Zakat.dc.html:67 `<span>` 14px/800 | normal |
| Tools/RecipientGrid.swift:28 | recipient chip | Zakat.dc.html:69 `<span>` 12.5px/600 | normal |
| Tools/ZakatCalculator.swift:154 | static field value | Zakat.dc.html `<input>` 20px/700 (inputs are normal) | normal |
| Tools/ZakatCalculator.swift:212 | result headline | Zakat.dc.html:~61 `<span>` 13px/800 | normal |
| Tools/ZakatCalculator.swift:213 | amount due | Zakat.dc.html:~61 `<span>` 26px/800 | normal |
| Tools/ZakatCalculator.swift:229 | field title | Zakat.dc.html:56 `<label>` 15px/800 | normal |
| Tools/NisabCard.swift:70 | tile title "Gold · 85 g" | Zakat.dc.html:~41 `<span>` 12px/700 | normal |
| Tools/NisabCard.swift:71 | tile total | Zakat.dc.html:~42 `<span>` 22px/800 | normal |
| Tools/NisabCard.swift:75 | per gram | Zakat.dc.html:~43 `<span>` 12px | normal |
| Tools/NisabCard.swift:102 | header "Nisab today" | Zakat.dc.html:37 `<span>` 12px/700 uppercase | normal |
| Tools/NisabCard.swift:107 | "Updated ..." | Zakat.dc.html:38 `<span>` 12px | normal |
| Learning/ReflectCard.swift:46 | "Your note is locked" | no frame (new state); nearest is a label | normal |
| Learning/ReflectCard.swift:71 | "Only saved on this device" | no frame; nearest is a 12px caption label | normal |
| Learning/ReflectCard.swift:78 | kicker "Reflect" | Belief1.dc.html:61 `<span>` 12px/700 uppercase | normal |
| Learning/KeyPoints.swift:17 | kicker "Key points" | Belief4.dc.html:55 `<span>` 12px/700 uppercase | normal |
| Learning/WordLinks.swift:48 | heading "Words from this lesson" | Belief4.dc.html:59 `<span>` 13px/700 | normal |
| Learning/WordLinks.swift:53 | word chip | Belief4.dc.html:60 `<a>` 13px/600 | normal |
| Navigation/ScreenHeader.swift:23 | greeting | Home.dc.html:~26 `<span>` | normal |
| Navigation/ScreenHeader.swift:25 | screen title | Home.dc.html:27 `<h1>` 26px/800, no line-height | normal |
| Primitives/TextArea.swift:88 | field label | Zakat.dc.html:56 `<label>`; text field itself is normal | normal |
| Navigation/LessonHeader.swift:50 | kicker | Wudu.dc.html:29 `<span>` 12px/700 uppercase | normal |
| Navigation/LessonHeader.swift:54 | meta line | Wudu.dc.html:29 `<span>` 12px | normal |
| Navigation/SectionHeading.swift:29 | kicker | Wudu.dc.html:111 `<span>` 12px/700 uppercase | normal |
| Navigation/SectionHeading.swift:31 | heading (h2/h3) | Wudu.dc.html:111 `<h2>` 20px/800, no line-height | normal |
| Navigation/UsoolTabBar.swift:94 | tab label | Home.dc.html:98 `<a>` 12px/700, no line-height | normal |
| Navigation/LessonTopBar.swift:52 | position "3 of 13" | Wudu.dc.html:29 `<span>` 12px/700 | normal |
| Primitives/Tag.swift:67 | tag label (key) | Wudu.dc.html:43 `<span>` 12px/800 chip | normal |
| Primitives/Tag.swift:68 | tag label (verbatim) | same | normal |
| Primitives/Chip.swift:77 | chip label | Main.dc.html:~91 `<button>` 13.5px/700 | normal |
| Primitives/UsoolButton.swift:138 | button title | Wudu.dc.html:174 `<a>` 16px/700, no line-height | normal |
| Primitives/OptionCard.swift:109 | option label | Main.dc.html:45 `<span>` 15px/700 | normal |
| Primitives/OptionCard.swift:113 | option sub-label | Main.dc.html:46 `<span>` 12.5px | normal |
| Schools/SchoolDiffCard.swift:63 | school chip | Wudu.dc.html:135 `<span>` 12px/800 | normal |
| Schools/SchoolDiffCard.swift:88 | "Your school" highlight label | no frame (highlight is new); nearest is the chip label | normal |
| Schools/SchoolDiffCard.swift:114 | kicker "The four schools" | Wudu.dc.html:~132 `<span>` 12px/700 uppercase | normal |
| Schools/SchoolDiffCard.swift:116 | heading | Wudu.dc.html:~132 `<span>` 18px/800 | normal |
| Schools/SchoolDiffCard.swift:120 | topic "What wudu requires" | Wudu.dc.html:134 `<span>` 15px/800 | normal |
| Schools/ImamCard.swift:36 | imam name | Schools.dc.html:53 `<span>` 17px/800 | normal |
| Schools/ImamCard.swift:37 | dates | Schools.dc.html:54 `<span>` 12.5px/700 | normal |
| Lesson/Renderer/LessonBlockParts.swift:22 | term heading | Wudu.dc.html term headings 16px/800 (nearest: step title) | normal |
| Lesson/Renderer/LessonBlockParts.swift:50 | "See ..." link row | frames' link rows are `<a>` 13px/700, no line-height | normal |
| Primitives/Card.swift:76, 77, 85, 86, 94, 95, 103, 111, 112, 120, 121 | previews of Card variants (11 lines) | follow the matching frame element: Today cards, labels and one-line values are `normal`; "A short description" lines are one-line samples | normal (preview) |
| Primitives/UsoolDivider.swift:22, 24 | previews | no frame | normal (preview) |
| Primitives/UsoolText.swift previews (5 sites) | style gallery | no frame | normal (preview) |
| Catalog/*.swift (`ComponentCatalog`, `CatalogPages`, `BlockCatalogPages`) | catalog harness labels | not shipped in a frame; follow a label | normal |

The remaining counted rows are the catalog and preview sites, which carry no design of their own.
