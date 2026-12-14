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
#endif
