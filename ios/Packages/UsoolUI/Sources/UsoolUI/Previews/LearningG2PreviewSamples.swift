#if DEBUG
import SwiftUI

extension ContinueCard {
    static let sampleKicker = "Continue · Stage 3 Worship"
    static let sampleTitle = "Wudu: the ritual washing"
    static let sampleMeta = "Lesson 3 of 13 · 9 steps · about 6 min"

    /// The Today screen's example (prototype Home).
    static func sample(essentialLabel: String? = "Essential", progress: Double) -> ContinueCard {
        ContinueCard(
            kicker: sampleKicker, essentialLabel: essentialLabel, title: sampleTitle, meta: sampleMeta,
            progress: progress, action: {}
        )
    }
}

extension DimensionCard {
    /// The prototype's example values (illustrative, PRD §5.4).
    struct Sample {
        let name: String
        let sub: String
        let progress: Double
    }

    static let samples: [Sample] = [
        Sample(name: "Islam", sub: "Practice", progress: 0.30),
        Sample(name: "Iman", sub: "Faith", progress: 0.55),
        Sample(name: "Ihsan", sub: "Refinement", progress: 0.10),
    ]
}

extension DhikrCounter {
    /// Copied by script from `ios/Usool/Resources/Localizable.xcstrings` (`today.dhikrKicker`,
    /// `today.dhikrSalawat`). Not typed by hand.
    static let sampleKicker = "Daily remembrance"
    static let sampleLine = "Send blessings on the Prophet ﷺ, ten times"
}
#endif
