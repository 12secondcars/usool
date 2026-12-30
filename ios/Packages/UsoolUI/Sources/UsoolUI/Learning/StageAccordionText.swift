import SwiftUI
import UsoolDesign

/// How far a stage has got, as the Path shows it on the stage badge (PRD §5.4). The caller works it out; the badge
/// shows it as a colour and VoiceOver hears it as words, so colour is never the only signal.
public enum StageBadge: CaseIterable, Sendable {
    /// Every lesson done: a green disc with a white number.
    case complete
    /// At least one lesson done: a gold-tint disc with a dark gold number.
    case partial
    /// Nothing done yet: a muted disc with a grey number.
    case none

    var fill: Color {
        switch self {
        case .complete: UsoolColor.Green.s700
        case .partial: UsoolColor.Surface.goldTint
        case .none: UsoolColor.Surface.muted
        }
    }

    var numberColor: Color {
        switch self {
        case .complete: UsoolColor.Brand.white
        case .partial: UsoolColor.Gold.s700
        case .none: UsoolColor.Text.muted
        }
    }
}

/// The words the accordion draws and speaks that no catalog holds elsewhere: generic, with the numbers as inputs
/// (counts come from the content pack, never from here). Key-style names with a default value, so a failed lookup
/// still speaks the words and never the key.
enum StageAccordionText {
    static func doneText(done: Int, of count: Int, locale: Locale, bundle: Bundle = .module) -> String {
        String(
            localized: "StageAccordion.done", defaultValue: "\(done) of \(count) done", bundle: bundle,
            locale: locale
        )
    }

    static func spokenStage(_ number: Int, locale: Locale, bundle: Bundle = .module) -> String {
        String(localized: "StageAccordion.stage", defaultValue: "Stage \(number)", bundle: bundle, locale: locale)
    }

    static func spokenBadge(_ badge: StageBadge, locale: Locale, bundle: Bundle = .module) -> String {
        switch badge {
        case .complete:
            String(
                localized: "StageAccordion.badge.complete", defaultValue: "Complete", bundle: bundle, locale: locale
            )
        case .partial:
            String(
                localized: "StageAccordion.badge.partial", defaultValue: "In progress", bundle: bundle, locale: locale
            )
        case .none:
            String(
                localized: "StageAccordion.badge.none", defaultValue: "Not started", bundle: bundle, locale: locale
            )
        }
    }

    static func spokenExpansion(isExpanded: Bool, locale: Locale, bundle: Bundle = .module) -> String {
        isExpanded
            ? String(localized: "StageAccordion.expanded", defaultValue: "Expanded", bundle: bundle, locale: locale)
            : String(localized: "StageAccordion.collapsed", defaultValue: "Collapsed", bundle: bundle, locale: locale)
    }
}
