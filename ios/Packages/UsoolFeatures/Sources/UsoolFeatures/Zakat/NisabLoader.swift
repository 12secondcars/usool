import Foundation
import UsoolAPI
import UsoolData
import UsoolDomain

/// One metal's line of the nisab: the grams it is measured in, their value, and the price of one gram.
struct NisabMetal: Codable, Equatable, Sendable {
    let grams: Int
    let total: Decimal
    let perGram: Decimal
}

/// Today's nisab in one currency, as `/nisab` gives it: the value of 85 g of gold and of 595 g of silver
/// (PRD §6.12).
struct NisabQuote: Codable, Equatable, Sendable {
    static let goldGrams = 85
    static let silverGrams = 595

    let currency: String
    let gold: NisabMetal
    let silver: NisabMetal
    let updated: Date

    /// Nil when the values cannot be a nisab (`Zakat.Nisab` refuses them), so nothing is calculated from them.
    var nisab: Zakat.Nisab? { Zakat.Nisab(gold: gold.total, silver: silver.total) }
}

extension NisabQuote {
    init(_ response: Components.Schemas.NisabResponse) {
        self.init(
            currency: response.currency,
            gold: NisabMetal(
                grams: Self.goldGrams, total: Self.decimal(response.gold.total),
                perGram: Self.decimal(response.gold.perGram)
            ),
            silver: NisabMetal(
                grams: Self.silverGrams, total: Self.decimal(response.silver.total),
                perGram: Self.decimal(response.silver.perGram)
            ),
            updated: response.updatedAt
        )
    }

    /// The number as the server wrote it: 14223.36 becomes exactly 14223.36, not the nearest binary value.
    private static func decimal(_ value: Double) -> Decimal {
        Decimal(string: String(value), locale: Locale(identifier: "en_US_POSIX")) ?? Decimal(value)
    }
}

struct NisabReading: Equatable, Sendable {
    let quote: NisabQuote
    /// The last value we had, served because the refresh failed.
    let isStale: Bool
}

enum NisabLoadError: Error, Equatable {
    /// The server does not price this currency (it answered 422).
    case unsupportedCurrency
    /// No answer and nothing cached.
    case unavailable
}

protocol NisabLoading: Sendable {
    func nisab(currency: String) async throws -> NisabReading
}

/// The server's nisab behind the 12-hour cache (`RemoteRoute.nisab`): the cached value while it is fresh, then the
/// network, then the last value if the refresh fails.
struct APINisabLoader: NisabLoading {
    private let cache: RemoteCacheRepository
    private let fetch: @Sendable (String) async throws -> NisabQuote

    init(cache: RemoteCacheRepository, fetch: @escaping @Sendable (String) async throws -> NisabQuote) {
        self.cache = cache
        self.fetch = fetch
    }

    init(client: UsoolAPIClient, cache: RemoteCacheRepository) {
        self.init(cache: cache) { NisabQuote(try await client.nisab(currency: $0)) }
    }

    func nisab(currency: String) async throws -> NisabReading {
        let fetch = fetch
        let result: RemoteCacheResult
        do {
            result = try await cache.data(for: .nisab(currency: currency)) {
                try JSONEncoder().encode(try await fetch(currency))
            }
        } catch UsoolAPIError.invalidRequest {
            throw NisabLoadError.unsupportedCurrency
        } catch {
            throw NisabLoadError.unavailable
        }
        guard let quote = try? JSONDecoder().decode(NisabQuote.self, from: result.data) else {
            throw NisabLoadError.unavailable
        }
        return NisabReading(quote: quote, isStale: result.isStale)
    }
}

/// A build that names no server: there is never a nisab to show.
struct UnavailableNisab: NisabLoading {
    func nisab(currency: String) async throws -> NisabReading { throw NisabLoadError.unavailable }
}

/// The UI tests' nisab (`-usool-nisab`): fixed CAD values, fresh, with the price per gram worked out to cents.
/// Any other currency is refused, as the server refuses one it does not price.
struct ScriptedNisab: NisabLoading {
    let gold: Decimal
    let silver: Decimal
    let updated: Date

    func nisab(currency: String) async throws -> NisabReading {
        guard currency == "CAD" else { throw NisabLoadError.unsupportedCurrency }
        let quote = NisabQuote(
            currency: "CAD",
            gold: NisabMetal(grams: NisabQuote.goldGrams, total: gold, perGram: Self.cents(gold, NisabQuote.goldGrams)),
            silver: NisabMetal(
                grams: NisabQuote.silverGrams, total: silver, perGram: Self.cents(silver, NisabQuote.silverGrams)
            ),
            updated: updated
        )
        return NisabReading(quote: quote, isStale: false)
    }

    private static func cents(_ total: Decimal, _ grams: Int) -> Decimal {
        var exact = total / Decimal(grams)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &exact, 2, .plain)
        return rounded
    }
}
