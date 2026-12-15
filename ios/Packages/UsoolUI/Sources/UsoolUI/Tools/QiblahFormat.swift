import Foundation

/// Number formatting shared by the Qiblah components. Values arrive as numbers; the text is made here with
/// `Measurement` format styles, so the separators, the degree sign and the unit follow the user's region.
enum QiblahFormat {
    /// "55°" (no decimals) or "54.6°" (one), in the locale's own digits and separators.
    static func degrees(_ value: Double, fractionDigits: Int = 0, locale: Locale) -> String {
        Measurement(value: value, unit: UnitAngle.degrees).formatted(
            .measurement(
                width: .narrow, usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(fractionDigits)).locale(locale)
            )
            .locale(locale)
        )
    }

    /// A bearing as it is shown: rounded to `fractionDigits`, and 360 (what 359.96 rounds to at one decimal) is 0, so
    /// the screen never says "360.0".
    static func bearing(_ value: Double, fractionDigits: Int) -> Double {
        let scale = pow(10, Double(fractionDigits))
        let rounded = (value * scale).rounded() / scale
        return rounded >= 360 ? 0 : rounded
    }

    /// "Qiblah, 54.6 degrees from north, north-east": the one VoiceOver wording for the bearing, used by the stats
    /// strip and by the mini card.
    static func spokenBearing(_ degrees: Double, direction: CompassPoint, locale: Locale) -> String {
        let number = number(bearing(degrees, fractionDigits: 1), fractionDigits: 1, locale: locale)
        let spoken = direction.spokenName
        return String(
            localized: "Qiblah, \(number) degrees from north, \(spoken)", bundle: .module, locale: locale
        )
    }

    /// The number alone, for the spoken form "54.6 degrees".
    static func number(_ value: Double, fractionDigits: Int, locale: Locale) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)).locale(locale))
    }

    /// "10,496 km". `usage: .asProvided` keeps kilometres whatever the region (the prototype always shows km). The
    /// formatter puts an ordinary space before the unit (checked for en_CA: U+0020), where a line could break, so it
    /// is made a no-break space: the number and its unit stay on one line.
    static func kilometres(_ value: Double, locale: Locale) -> String {
        Measurement(value: value, unit: UnitLength.kilometers).formatted(
            .measurement(
                width: .abbreviated, usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(0)).locale(locale)
            )
            .locale(locale)
        )
        .replacingOccurrences(of: " ", with: "\u{00A0}")
    }
}
