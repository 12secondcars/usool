# 03 · Design System

**Product:** Usool · **Status:** v2.0, **locked** for the MVP · **Last updated:** 1 Dec 2026
**Source of truth:** the Claude Design prototype. Every value below was extracted from its screens (inline styles across all 64 frames), not invented. If code and this doc disagree, this doc wins; if this doc and the prototype disagree, raise it before changing either.
**Reads with:** 11 UI Kit (components built from these tokens)
**v2.0 change:** values are unchanged. The token file is now Swift (`UsoolDesign`, §9), sizes are iOS points only, and text scaling follows Dynamic Type.

---

## 1. Design principles

1. **Calm, not clinical.** Warm off-white canvas, generous line height, no hard shadows. It should feel like a well-made book, not a dashboard.
2. **One idea per card.** Every card answers one question ("When is the next prayer?", "What's my next lesson?").
3. **Arabic is honoured, never decorative.** Arabic text always has its transliteration and meaning next to it, is set in a proper Naskh face, and is never used as a texture except the faint geometric pattern on the Opening screen.
4. **Show every school, recommend one path.** Differences are visible but never alarming: same card style, neutral language, "All four are sound."
5. **Tap targets are generous; text is readable.** 44 pt minimum target, 12 pt minimum text, 4.5:1 contrast for anything under 18 pt.
6. **No guilt.** No red badges for missed prayers, no streak loss, no countdown pressure. Red-orange is used for one thing only: a wrong quiz answer, followed by an explanation.

---

## 2. Colour

### 2.1 Brand palette (fixed by the founder)

| Token | Hex | Name | Use |
|---|---|---|---|
| `brand.green` | `#009000` | Akhdar | Icons, segmented lesson progress, the Opening loading bar on black, selected outlines, large Quran text, compass aligned ring. Continuous progress fills use `green.700`. |
| `brand.white` | `#FFFFFF` | Abyad | Cards, lesson pages, text on green and on black |
| `brand.black` | `#000000` | Aswad | Headings, the feature cards (Next prayer, Nisab), Opening screen |
| `brand.blue` | `#1A5F8D` | Azraq | Keyboard focus ring, Hanafi school colour |
| `brand.gold` | `#AF934C` | Gold | Accents on black, the logo, highlights, done-prayer ticks |

### 2.2 Accessible shades (use these for text and buttons)

`#009000` on white is 4.2:1 and `#AF934C` on white is 3.0:1, both below the 4.5:1 small text needs. So:

| Token | Hex | Use |
|---|---|---|
| `green.700` (action) | `#007A00` | Primary buttons, links, small green text, active tab label |
| `green.800` (pressed) | `#005C00` | Pressed state |
| `green.900` | `#003D00` | Text on green tint (success result) |
| `gold.700` (text) | `#7A6635` | Small gold text: kickers, "Recommended" tag, counts; the next-prayer card outline (3:1 non-text contrast, PRD §9 row 17) |
| `gold.900` | `#3B3220` | Text on gold tint |

### 2.3 Neutrals and surfaces

| Token | Hex | Use |
|---|---|---|
| `surface.canvas` | `#FAF8F3` | App background behind cards |
| `surface.card` | `#FFFFFF` | Cards, sheets |
| `surface.goldTint` | `#F6F2E8` | Daily remembrance, "Recommended" tag, partial stage badge |
| `surface.greenTint` | `#E6F4E6` | "Essential" tag, correct answer, aligned compass, success result |
| `surface.blueTint` | `#E6EEF4` | Hanafi chip background |
| `surface.muted` | `#F0EEE8` | Not-started stage badge, below-nisab result |
| `track` | `#ECEAE3` | Progress bar track |
| `border.default` | `#E1DFD7` | Card borders, unselected options, tab bar top border |
| `border.subtle` | `#E7E5DE` / `#E6E4DD` | Dividers inside cards (consolidate to `#E7E5DE`) |
| `border.radioOff` | `#B9BDB8` | Unselected radio ring |
| `text.primary` | `#000000` | Headings, titles |
| `text.body` | `#222222` | Lesson body text |
| `text.secondary` | `#4A4A4A` | Intro paragraphs |
| `text.muted` | `#5E5E5E` | Meta lines, inactive tab labels, captions |
| `text.onDark` | `#FFFFFF` | On black |
| `text.onDarkMuted` | `#D4D4D4` | Secondary text on black |
| `ring.todo` | `#4DA64D` | Un-ticked prayer circle on the black card |
| `feedback.wrong` | `#C2410C` border, `#FDF0E9` fill | Wrong quiz answer only |

### 2.4 The four schools

Fixed mapping, used for chips, selectors and comparison rows. Never use these colours to mean anything else.

| School | Solid | Chip fill | Chip text |
|---|---|---|---|
| Hanafi | `#1A5F8D` | `#E6EEF4` | `#1A5F8D` |
| Maliki | `#007A00` | `#E6F4E6` | `#007A00` |
| Shafiʿi | `#7A6635` | `#F6F2E8` | `#7A6635` |
| Hanbali | `#000000` | `#F0EEE8` | `#000000` |
| Not sure yet | `#3A3A3A` | `#F0EEE8` | `#3A3A3A` |

### 2.5 Dark mode

**Not in the MVP.** The app is light, with two deliberately black surfaces (Opening screen and feature cards). The app sets `.preferredColorScheme(.light)` at the root and `UIUserInterfaceStyle = Light` in Info.plist so system Dark Mode never produces broken colours. Phase 2 may add dark mode; when it does, the black feature cards become `#111111` with a `#2A2A2A` border so they still read as "feature".

---

## 3. Typography

### 3.1 Families

| Role | Family | Weights | Licence |
|---|---|---|---|
| Latin UI and body | **Plus Jakarta Sans** | 400, 500, 600, 700, 800 | SIL OFL (Google Fonts) |
| Arabic (all Arabic text, including Quran) | **Amiri** | 400, 700 | SIL OFL (Google Fonts) |

Both are bundled in the app as `.ttf` files listed under `UIAppFonts` in Info.plist (no network font loading). Fallback: the system font. The OFL licence text ships in Settings → About → Licences.

### 3.2 Type scale

Sizes in iOS points. Every style is created with `Font.custom(_:size:relativeTo:)` so it scales with Dynamic Type; the "Relative to" column is the system style it scales with. See §8.

| Token | Size | Weight | Line height | Letter spacing | Relative to | Use |
|---|---|---|---|---|---|---|
| `display` | 30 | 800 | 1.15 | −0.02em | `.largeTitle` | Next prayer name on the black card, Opening wordmark |
| `title.l` | 26 | 800 | 1.15 | −0.02em | `.title` | Screen titles ("Today", "Your path", lesson titles) |
| `title.m` | 22 | 800 | 1.25 | −0.01em | `.title2` | Section headings in lessons, time on the black card (500, `#D4D4D4`) |
| `title.s` | 19 | 800 | 1.25 | −0.01em | `.title3` | Card titles in lessons |
| `headline` | 18 | 800 | 1.25 | −0.01em | `.headline` | Step titles, Continue card title |
| `body.l` | 16 | 400 to 700 | 1.6 | 0 | `.body` | Primary buttons (700), long-form intros |
| `body` | 15 | 400 to 700 | 1.55 | 0 | `.body` | Option labels (700), quiz options (600) |
| `body.s` | 14 | 400 to 700 | 1.55 | 0 | `.callout` | Lesson body, step body, labels (700) |
| `body.xs` | 13.5 | 400 to 600 | 1.5 | 0 | `.subheadline` | Most dense content: schools cards, Names meanings (the most-used size in the prototype) |
| `caption` | 13 | 400 to 600 | 1.5 | 0 | `.footnote` | Meta lines, small descriptions |
| `caption.s` | 12.5 | 400 to 700 | 1.45 | 0 | `.caption` | Option sub-labels, step counts |
| `micro` | 12 | 600 to 800 | 1.45 | 0 | `.caption` | Tags, tab labels |
| `kicker` | 12 | 700 | 1.45 | 0.05 to 0.06em, UPPERCASE | `.caption` | "NEXT PRAYER", "CONTINUE · STAGE 3 WORSHIP", "THE FOUR SCHOOLS" |
| `transliteration.l` | 24 | 600 | 1.35 | 0 | `.title2` | Transliteration in Large steps, read from the floor (PRD 6.8: 24 pt; added for G3-10, 31 Dec 2026, no frame) |

Nothing below 12 pt, ever. The table's line height applies to text the design declares a line height for, on the text itself or on an ancestor it inherits from (table cells and list items inherit theirs from the table or list); everything else keeps the font's own line, as the prototype's CSS `normal` does (kickers, tags, chips, buttons, tab labels, counts, meta lines, screen titles, text fields). Declared text (prose, list items, table cells, quotations, lesson and step titles) uses `lineHeight × size`, the distance between two baselines, set with `.lineHeight(.exact(points:))` (iOS 26) through `UsoolText`'s `lineHeight: .declared`, `RichText` or `SchoolFooter`, the points scaling with Dynamic Type like the font. Never use `.lineSpacing` for Latin text: SwiftUI adds it on top of the font's own line, so it overshoots the prototype's CSS line height. Letter spacing is `em × size`: `.kerning` where it is positive (the kicker), `.tracking` where it is negative or the ligature-free hairline (H-42 i, 28 Dec 2026). The two draw the same; with `.tracking` the catalog audit reported the kickers as clipped and with `.kerning` it does not, for a reason not yet known.

Exception: the Opening dedication uses the frame's 1.5 line height (ADR 025 addendum, 17 Dec 2026).

### 3.3 Arabic

| Token | Size | Line height | Use |
|---|---|---|---|
| `arabic.quran` | 26 to 28 | 1.9 | Quran verses in lessons and the prayer walkthrough |
| `arabic.l` | 28 | 1.6 | Bismillah on Opening and Welcome, prayer name on the black card |
| `arabic.m` | 24 | 1.6 | Duʿaʾ text, Opening "صَدَقَةٌ جَارِيَةٌ" |
| `arabic.s` | 20 to 22 | 1.6 | Word cards, Names |

Rules:
- Set right-to-left layout on the Arabic view only (`.environment(\.layoutDirection, .rightToLeft)` and trailing alignment as seen by the reader); the screen stays left-to-right. Tag the text for VoiceOver with `accessibilitySpeechLanguage = "ar"` on an `AttributedString`.
- Quran text uses the verified Uthmani text (Content Spec §6). Never re-type or "fix" vowel marks by hand.
- Verse separators: `۝`.
- Order in a phrase block, top to bottom: **Arabic → transliteration (italic or 600 weight, `text.body`) → English meaning (`text.muted`)**. The prayer walkthrough can hide the Arabic line; transliteration and English stay.
- Transliteration conventions: ʿ for ʿayn, ʾ for hamza, no macrons, hyphens between joined words (Bismillahir-Rahmanir-Rahim). See Content Spec §3.

---

## 4. Spacing, layout and shape

### 4.1 Spacing scale (4-pt base)

`2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 40, 52, 64`

| Token | Value | Use |
|---|---|---|
| `screen.padX` | 20 | Left and right padding on every tab screen |
| `screen.padTop` | 52 | Below the status bar on tab screens (safe-area inset + 8 in code) |
| `stack.section` | 16 | Gap between cards on Today and similar |
| `stack.card` | 10 to 12 | Gap between items inside a card |
| `card.pad` | 16 (lists), 18 (feature cards) | Card inner padding |
| `option.pad` | 12 × 16 | Option buttons, quiz answers |

Note on `card.pad`: at accessibility text sizes a card may opt into 8 pt sides (`scale[4]`) when its running text would otherwise break mid-word; the option belongs to `Card` (ADR 025 addendum).

### 4.2 Layout

- Design width 390 pt (the prototype's frames). Must also work at 375 pt (iPhone SE) and up to 440 pt (largest current iPhones). Content is a single column, portrait only.
- Tab screens: header → stacked cards → custom bottom tab bar (78 pt tall, 14 pt bottom padding, plus the safe-area inset). The system tab bar is hidden; the custom bar is drawn to match the prototype, not the iOS 26 floating style.
- Lesson screens: back button, progress label ("1 / 8"), kicker, title, meta ("6 min read · Essential"), body, then Key points → Words from this lesson → Reflect → Next button.
- Sticky elements: only the tab bar and, on lessons, the top bar. Never a sticky CTA over content.

### 4.3 Radius

| Token | Value | Use |
|---|---|---|
| `radius.xs` | 3 | Progress bars, unit blocks on prayer cards |
| `radius.s` | 8 | Tags (Essential, Recommended, school chips) |
| `radius.m` | 12 | Small inner panels, inputs |
| `radius.l` | 16 | Option buttons, quiz answers, dimension cards, result boxes |
| `radius.xl` | 18 to 20 | Standard cards, step cards |
| `radius.2xl` | 22 | Feature cards (black Next prayer card) |
| `radius.pill` | height ÷ 2 | Buttons (56 → 28, 44 → 22), icon buttons, chips (44 → 20). Icon buttons are `Circle()`. Text buttons are a continuous `RoundedRectangle` whose radius is half the button's standard height (28 or 22) at every text size, so the corners never cut into the first and last lines of a wrapped title; at the standard height it looks like a capsule. Text buttons have 24 pt sides, 16 pt at accessibility sizes (ADR 025). |

Use `RoundedRectangle(cornerRadius:style: .continuous)` for all cards.

### 4.4 Borders and elevation

- Elevation is expressed with **borders, not shadows**: 1 pt `border.default` on cards.
- Selected state: 2 pt `brand.green` border (options), or solid school colour fill (school chips).
- Next prayer: 2 pt `brand.gold` border.
- The only shadow allowed: none in the MVP. (System sheets keep their own presentation.)

---

## 5. Iconography and imagery

- Line icons, 24 pt grid, 1.5 to 1.8 pt stroke, rounded caps, drawn in `text.muted` (inactive) or `green.700` (active). Use one icon set throughout: Lucide, exported as template PDF or SVG assets in the asset catalog, is closest to the prototype. Pick it in G0 and never mix with SF Symbols, except where the system draws its own (share sheet, system alerts).
- **Logo:** two overlapping squares (one rotated 45°) forming an eight-pointed star, gold stroke, with a green dot in the centre. Wordmark "Usool" in Plus Jakarta Sans 800, −0.02em. App icon generated from the same mark on black.
- **Opening pattern:** a faint eight-point geometric pattern at 14% opacity on black.
- **No photographs of people, no depictions of prophets, no images of the Kaʿbah as decoration.** The qiblah compass uses a simple cube glyph for the Kaʿbah.
- No illustrations of people praying in the MVP; positions are taught with words. Phase 2 may add simple line diagrams of the positions, approved through the content gate before they ship.

---

## 6. Interaction rules

| Rule | Value |
|---|---|
| Minimum tap target | 44 × 44 pt (tabs are 64 × 48) |
| Press feedback | Opacity to 0.82 while pressed, the whole control faded as one layer (one shared modifier composites it first), and none while disabled, by its own flag or an ancestor's (ADR 025) |
| Transition, colour and opacity | 120 to 150 ms, ease-out |
| Compass dial rotation | 220 ms ease-out, always the short way round |
| Focus ring (Full Keyboard Access, Switch Control) | 3 pt `brand.blue`, 2 pt offset |
| Reduce Motion on (`accessibilityReduceMotion`) | All transitions and the Opening loading bar stop; content swaps instantly |
| Haptics (`.sensoryFeedback`) | `.success` once when the compass aligns within ±5°; `.increase` on each dhikr tap; nothing else |
| Back | Lessons: top-left back to Path. Guides opened from Today return to Today. Swipe-back stays enabled |
| Errors | Inline, beneath the thing that failed, plain words, one action ("Try again") |
| Loading | Placeholder blocks in `surface.muted` (or `.redacted`) for under 1 s waits; never a spinner over content |
| Empty states | Always say what will appear and how to make it appear (Content Spec §7) |
| Destructive actions | Only "Reset progress" in Settings; confirm with a second tap on a clearly labelled button |

**Quiz feedback:** correct → green tint, 2 pt green border, "That's right." Wrong → `#FDF0E9` fill, 2 pt `#C2410C` border, "Not quite. Here's why:" and the explanation. Always shown; never a buzzer, never a lost life.

**Progress:** continuous fills are green (`green.700`) on `track`; Today's three-dimension bars use gold. The stage bars on Path and Tour are gold on their own track until the stage is complete, then `green.700` (`Path.dc.html:52,156`; `TourBody.dc.html:83,334`, where the sample stages are all unfinished). Completed lessons get a green tick; the current lesson a gold ring.

---

## 7. Voice and tone

- Plain English, short sentences, second person ("you").
- **"God" in English copy; "Allah" when explaining the name itself or in Arabic.** The Prophet's name is followed by ﷺ.
- Gloss every Arabic term on first use in a lesson ("ritual washing (wudu)").
- Encourage, never scold: "There's no penalty for getting it wrong." "Steady beats fast."
- Rulings are stated plainly and attributed to the school ("in the Maliki school"); differences end with "All four are sound. Follow your own school consistently, and ask a teacher of that school when something is unclear."
- Never use em dashes in UI copy; use commas, colons or full stops.
- Disclaimers are short and honest: "This is a learning aid, not a ruling."

---

## 8. Accessibility (non-negotiable for the MVP)

Target: **WCAG 2.2 AA**, plus Apple's Human Interface Guidelines for accessibility.

- Contrast: 4.5:1 for text under 18 pt (or 14 pt bold); 3:1 for large text and UI boundaries. Use the accessible shades in §2.2. Respect Increase Contrast where it helps (borders darken to `text.muted`).
- Dynamic Type up to the largest accessibility size (**AX5**) without clipping or overlap; cards grow, rows wrap, nothing truncates mid-word, horizontal layouts switch to vertical at accessibility sizes. Arabic scales too. Two texts cap, and each shows the large content viewer on long press (`.accessibilityShowsLargeContentViewer()`): the tab bar labels cap at AX1, and the title of the lesson's Next lesson button (`NextLessonButton`) caps at AX4, because its word "understanding" in "Check your understanding" is wider than the button's label at AX5 on a small screen (ADR 025). No other text caps.
- VoiceOver: every icon button has a label ("Replay the app tour", "Your circle", "Count one blessing"). Prayer ticks announce "Fajr, 6:04 AM, prayed". Arabic blocks are read with the Arabic voice and the transliteration and meaning follow.
- Reading order matches visual order; lesson headings carry the header trait so the rotor's Headings works.
- Reduce Motion respected (§6). No flashing.
- Colour is never the only signal: Essential and Recommended have text labels; correct and wrong answers have text verdicts; the aligned compass also says "You're facing the qiblah".
- Touch targets ≥ 44 pt; spacing between adjacent targets ≥ 8 pt.
- Bold Text, Button Shapes and Smart Invert produce no broken layouts (images and the logo use `.accessibilityIgnoresInvertColors()`).

---

## 9. Token file (for engineers)

The tokens live in `ios/Packages/UsoolDesign/Sources/UsoolDesign/Tokens.swift` and are the only place colour values or font sizes may appear in app code (SwiftLint custom rules reject colour literals and system font sizes anywhere else).

```swift
import SwiftUI

public enum UsoolColor {
  public enum Brand {
    public static let green = Color(hex: 0x009000), white = Color(hex: 0xFFFFFF), black = Color(hex: 0x000000)
    public static let blue  = Color(hex: 0x1A5F8D), gold  = Color(hex: 0xAF934C)
  }
  public enum Green { public static let s700 = Color(hex: 0x007A00), s800 = Color(hex: 0x005C00), s900 = Color(hex: 0x003D00) }
  public enum Gold  { public static let s700 = Color(hex: 0x7A6635), s900 = Color(hex: 0x3B3220) }
  public enum Surface {
    public static let canvas = Color(hex: 0xFAF8F3), card = Color(hex: 0xFFFFFF), goldTint = Color(hex: 0xF6F2E8)
    public static let greenTint = Color(hex: 0xE6F4E6), blueTint = Color(hex: 0xE6EEF4), muted = Color(hex: 0xF0EEE8)
  }
  public static let track = Color(hex: 0xECEAE3)
  public enum Border { public static let `default` = Color(hex: 0xE1DFD7), subtle = Color(hex: 0xE7E5DE), radioOff = Color(hex: 0xB9BDB8) }
  public enum Text {
    public static let primary = Color(hex: 0x000000), body = Color(hex: 0x222222), secondary = Color(hex: 0x4A4A4A)
    public static let muted = Color(hex: 0x5E5E5E), onDark = Color(hex: 0xFFFFFF), onDarkMuted = Color(hex: 0xD4D4D4)
  }
  public enum Ring { public static let todo = Color(hex: 0x4DA64D), focus = Color(hex: 0x1A5F8D) }
  public enum Feedback { public static let wrongBorder = Color(hex: 0xC2410C), wrongFill = Color(hex: 0xFDF0E9) }
  public struct SchoolColors: Sendable { public let solid: Color; public let fill: Color }
  public enum School {
    public static let hanafi  = SchoolColors(solid: Color(hex: 0x1A5F8D), fill: Color(hex: 0xE6EEF4))
    public static let maliki  = SchoolColors(solid: Color(hex: 0x007A00), fill: Color(hex: 0xE6F4E6))
    public static let shafii  = SchoolColors(solid: Color(hex: 0x7A6635), fill: Color(hex: 0xF6F2E8))
    public static let hanbali = SchoolColors(solid: Color(hex: 0x000000), fill: Color(hex: 0xF0EEE8))
    public static let unsure  = SchoolColors(solid: Color(hex: 0x3A3A3A), fill: Color(hex: 0xF0EEE8))
  }
}

public enum UsoolRadius { public static let xs: CGFloat = 3, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 20, xxl: CGFloat = 22 }
public enum UsoolSpace { public static let scale: [CGFloat] = [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 40, 52, 64] }
public enum UsoolFontName { public static let sans = "PlusJakartaSans", arabic = "Amiri" }   // PostScript family names; weights resolved per file
public enum UsoolMotion { public static let fast = 0.12, base = 0.15, dial = 0.22; public static let pressOpacity = 0.82 }
```

`Color(hex:)` is a small internal initializer inside `UsoolDesign` and is not exported. Type styles (§3.2, §3.3) are exposed as `UsoolFont.display`, `UsoolFont.titleL` and so on, each built with `relativeTo:` from the table.

---

## 10. Change control

The system is **locked** for the MVP. To change a token or rule: open an ADR (`docs/adr/NNN-design-<topic>.md`) with the reason, a before/after snapshot of every affected component, and the contrast check. `swiftui-builder` implements, the orchestrator reviews against the prototype, the founder approves.
