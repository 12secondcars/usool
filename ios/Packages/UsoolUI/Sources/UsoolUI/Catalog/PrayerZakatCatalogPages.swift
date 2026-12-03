#if DEBUG
import SwiftUI
import UsoolDesign

struct PrayerStepCatalogPage: View {
    private let takbir = PrayerStep.Phrase(
        arabic: PreviewSamples.prayerStep1Arabic, transliteration: PreviewSamples.prayerStep1Transliteration,
        english: PreviewSamples.prayerStep1English
    )

    var body: some View {
        PrayerStep(
            label: PreviewSamples.prayerStep1Label, posture: .standing, title: PreviewSamples.prayerStep1Title,
            text: PreviewSamples.prayerStep1Body, phrases: [takbir]
        )
        PrayerStep(
            label: PreviewSamples.prayerStep4Label, posture: .bowing, title: PreviewSamples.prayerStep4Title,
            text: "Instruction text.", phrases: [takbir], note: PreviewSamples.prayerStep2Note
        )
        PrayerStep(
            label: PreviewSamples.prayerStep6Label, posture: .prostration, title: PreviewSamples.prayerStep6Title,
            text: PreviewSamples.prayerStep6Body, phrases: [takbir], showArabic: false
        )
        PrayerStep(
            label: PreviewSamples.prayerStep7Label, posture: .sitting, title: PreviewSamples.prayerStep7Title,
            text: "Instruction text."
        )
    }
}

struct PrayerStructureTableCatalogPage: View {
    var body: some View {
        PrayerStructureTable(
            columns: PreviewSamples.structureColumns,
            rows: PreviewSamples.structureRows.map {
                PrayerStructureRow(prayer: $0[0], units: $0[1], firstTwo: $0[2], sittings: $0[3])
            },
            note: PreviewSamples.structureNote
        )
    }
}

struct ImamCardCatalogPage: View {
    var body: some View {
        ForEach([TagSchool.hanafi, .maliki, .shafii, .hanbali], id: \.self) { school in
            ImamCard(
                school: school, arabicName: PreviewSamples.imamArabic, name: PreviewSamples.imamName,
                dates: PreviewSamples.imamDates, text: PreviewSamples.imamText
            )
        }
    }
}

struct NisabCardCatalogPage: View {
    var body: some View {
        // Neutral figures: the catalog never carries a real nisab value.
        NisabCard(
            currencyCode: "CAD", updated: Date(timeIntervalSince1970: 1_795_996_800),
            gold: .init(grams: 85, total: 1000, perGram: 10), silver: .init(grams: 595, total: 500, perGram: 1)
        )
    }
}

struct ZakatCalculatorCatalogPage: View {
    private static let texts = ZakatCalculator.Texts(title: PreviewSamples.zakatTitle, hint: PreviewSamples.zakatHint)

    /// Picks a state by size so the page can show all three. It is not the zakah rule.
    private static func result(_ value: Decimal) -> ZakatCalculatorResult {
        switch value {
        case 20_000...:
            ZakatCalculatorResult(
                state: .aboveBoth, headline: PreviewSamples.zakatHeadAbove, due: 500,
                note: PreviewSamples.zakatNoteAbove
            )
        case 1_000...:
            ZakatCalculatorResult(
                state: .betweenSilverAndGold, headline: PreviewSamples.zakatHeadBetween, due: 200,
                note: PreviewSamples.zakatNoteBetween
            )
        default:
            ZakatCalculatorResult(
                state: .belowNisab, headline: PreviewSamples.zakatHeadBelow, due: 0,
                note: PreviewSamples.zakatNoteBelow
            )
        }
    }

    var body: some View {
        ForEach(["20000", "8000", "500", ""], id: \.self) { amount in
            ZakatCalculator(texts: Self.texts, currencyCode: "CAD", initialAmount: amount, result: Self.result)
        }
    }
}

struct RecipientGridCatalogPage: View {
    var body: some View {
        RecipientGrid(title: PreviewSamples.recipientsTitle, items: PreviewSamples.recipientsItems)
    }
}
#endif
