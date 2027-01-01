import SwiftUI
import UsoolDesign
import UsoolDomain
import UsoolUI

/// What the zakah lesson draws in the renderer's live slots: the nisab card (or, before it loads or when it cannot,
/// a line saying so) and the calculator once there is a nisab to measure against.
struct ZakatLiveView: View {
    let model: ZakatModel
    let content: ZakatContent
    let slot: LessonLiveContent

    var body: some View {
        switch slot {
        case .nisab: nisab
        case .zakatCalculator: calculator
        case .prayerTimes: EmptyView()
        }
    }

    @ViewBuilder private var nisab: some View {
        switch model.state {
        case .loading:
            Callout(content.loading)
                .accessibilityIdentifier("zakat.loading")
        case .unavailable:
            Callout(content.unavailable) { retry() }
                .accessibilityHint(Text(verbatim: content.tryAgain))
                .accessibilityIdentifier("zakat.unavailable")
        case let .ready(reading):
            VStack(alignment: .leading, spacing: UsoolSpace.scale[6]) {
                NisabCard(
                    currencyCode: reading.quote.currency, updated: reading.quote.updated,
                    gold: Self.metal(reading.quote.gold), silver: Self.metal(reading.quote.silver)
                )
                if reading.isStale {
                    Callout(content.failed(updated: reading.quote.updated)) { retry() }
                        .accessibilityHint(Text(verbatim: content.tryAgain))
                        .accessibilityIdentifier("zakat.stale")
                }
            }
        }
    }

    @ViewBuilder private var calculator: some View {
        if let reading = model.reading, let nisab = reading.quote.nisab {
            let content = content
            ZakatCalculator(
                texts: content.calculatorTexts(currency: reading.quote.currency),
                currencyCode: reading.quote.currency, initialAmount: ZakatModel.startingAmount
            ) { amount in
                content.result(Zakat.result(amount: amount, nisab: nisab))
            }
            // A new currency is a new calculator, with the starting amount again.
            .id(reading.quote.currency)
        }
    }

    private func retry() {
        Task { await model.load() }
    }

    private static func metal(_ metal: NisabMetal) -> NisabCard.Metal {
        NisabCard.Metal(grams: metal.grams, total: metal.total, perGram: metal.perGram)
    }
}
