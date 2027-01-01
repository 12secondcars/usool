import Foundation
import UsoolDomain
import UsoolUI

/// The zakah lesson's live words, from the catalog's `zakat.*` keys (docs/09 §7.18, verbatim from
/// prototype/Zakat.dc.html where the frame has them) and `error.nisabFailed` (§7.7). The nisab card carries its own.
struct ZakatContent {
    let loading: String
    let unavailable: String
    let tryAgain: String
    private let copy: AppCopy
    private let locale: Locale
    private let timeZone: TimeZone

    init(copy: AppCopy, locale: Locale = .current, timeZone: TimeZone = .current) {
        self.copy = copy
        self.locale = locale
        self.timeZone = timeZone
        loading = copy("zakat.loading")
        unavailable = copy("zakat.unavailable")
        tryAgain = copy("error.nisabFailed.action")
    }

    func calculatorTexts(currency: String) -> ZakatCalculator.Texts {
        ZakatCalculator.Texts(
            title: copy("zakat.calculator.title"), hint: copy("zakat.calculator.hint", ["currency": currency])
        )
    }

    /// The calculator's box for one result: its state, headline, the due amount in cents, and the note.
    func result(_ result: Zakat.Result) -> ZakatCalculatorResult {
        let (state, key): (ZakatCalculatorResult.State, String) = switch result.band {
        case .aboveBoth: (.aboveBoth, "aboveBoth")
        case .aboveSilverBelowGold: (.betweenSilverAndGold, "between")
        case .belowNisab: (.belowNisab, "below")
        }
        return ZakatCalculatorResult(
            state: state, headline: copy("zakat.result.\(key)"), due: result.roundedDue,
            note: copy("zakat.result.\(key)Note")
        )
    }

    /// "Couldn't update the nisab. Showing the last value we had, from {date}." under a stale nisab card.
    func failed(updated: Date) -> String {
        var style = Date.FormatStyle(date: .abbreviated).locale(locale)
        style.timeZone = timeZone
        let body = copy("error.nisabFailed.body", ["date": updated.formatted(style)])
        return "\(copy("error.nisabFailed.title")). \(body)"
    }
}
