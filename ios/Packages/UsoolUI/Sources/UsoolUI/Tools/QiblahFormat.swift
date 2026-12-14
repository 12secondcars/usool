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

    /// The number alone, for the spoken form "54.6 degrees".
    static func number(_ value: Double, fractionDigits: Int, locale: Locale) -> String {
        value.formatted(.number.precision(.fractionLength(fractionDigits)).locale(locale))
    }

    /// "10,496 km". `usage: .asProvided` keeps kilometres whatever the region (the prototype always shows km).
    static func kilometres(_ value: Double, locale: Locale) -> String {
        Measurement(value: value, unit: UnitLength.kilometers).formatted(
            .measurement(
                width: .abbreviated, usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(0)).locale(locale)
            )
            .locale(locale)
        )
    }
}
