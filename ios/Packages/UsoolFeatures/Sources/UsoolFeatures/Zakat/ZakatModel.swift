import Foundation
import Observation
import UsoolDomain

/// The zakah lesson's live parts (G3-13, PRD §6.12): today's nisab in the user's currency and the calculator's
/// result for an amount. The currency is the one chosen in Settings, else the device region's, else CAD; one the
/// server does not price falls back to CAD. The arithmetic is `Zakat`'s; this model only fetches and keeps the
/// nisab.
@MainActor
@Observable
final class ZakatModel {
    enum State: Equatable {
        case loading
        case ready(NisabReading)
        /// No nisab has ever loaded (or the feed's values are not a nisab), so there is nothing to show.
        case unavailable
    }

    static let fallbackCurrency = "CAD"
    /// The calculator's first amount, as the frame has it (8,000).
    static let startingAmount = "8000"

    private(set) var state: State = .loading
    let preferredCurrency: String
    private let loader: any NisabLoading

    init(loader: any NisabLoading, chosenCurrency: String?, regionCurrency: String?) {
        self.loader = loader
        preferredCurrency = chosenCurrency ?? regionCurrency ?? Self.fallbackCurrency
    }

    var reading: NisabReading? {
        if case let .ready(reading) = state { reading } else { nil }
    }

    /// The currency the nisab is shown in: the quote's once there is one.
    var currencyCode: String { reading?.quote.currency ?? preferredCurrency }

    /// Loads, or tries again. A value already shown stays, marked stale, if the new attempt fails.
    func load() async {
        if reading == nil { state = .loading }
        do {
            state = .ready(try await read(preferredCurrency))
        } catch NisabLoadError.unsupportedCurrency where preferredCurrency != Self.fallbackCurrency {
            do {
                state = .ready(try await read(Self.fallbackCurrency))
            } catch {
                state = failedState
            }
        } catch {
            state = failedState
        }
    }

    /// Where `amount` sits against today's nisab; nil until there is one.
    func result(for amount: Decimal) -> Zakat.Result? {
        reading?.quote.nisab.map { Zakat.result(amount: amount, nisab: $0) }
    }

    private func read(_ currency: String) async throws -> NisabReading {
        let reading = try await loader.nisab(currency: currency)
        guard reading.quote.nisab != nil else { throw NisabLoadError.unavailable }
        return reading
    }

    private var failedState: State {
        reading.map { .ready(NisabReading(quote: $0.quote, isStale: true)) } ?? .unavailable
    }
}
