import SwiftUI

/// Type styles from 03 §3.2 and §3.3. Every font is `Font.custom(_:size:relativeTo:)`, so it scales with Dynamic Type.
/// Nothing is below 12 pt.
public enum UsoolFont {
    /// A hairline of tracking for Latin styles that have none. Non-zero tracking turns off optional ligatures, so
    /// transliterations keep the dotted i ("Hanafi", "Shafiʿi", "Fiqh", never "Hanafı"), which matters to a reader
    /// learning the words, and the accessibility audit stops reading the fi/fl ligatures as clipped text.
    public static let ligatureFreeTracking: CGFloat = 0.01

    /// Latin UI and body styles (03 §3.2).
    public enum Style: CaseIterable, Sendable {
        case display, titleL, titleM, titleS, headline
        case bodyL, body, bodyS, bodyXS
        case caption, captionS, micro, kicker
        /// Transliteration in Large steps, read from the floor during prayer (PRD 6.8: 24 pt).
        case transliterationL

        public var size: CGFloat {
            switch self {
            case .display: 30
            case .titleL: 26
            case .titleM: 22
            case .titleS: 19
            case .headline: 18
            case .bodyL: 16
            case .body: 15
            case .bodyS: 14
            case .bodyXS: 13.5
            case .caption: 13
            case .captionS: 12.5
            case .micro, .kicker: 12
            case .transliterationL: 24
            }
        }

        /// Multiple of the size (line height 1.15 means `lineHeight == 1.15`).
        public var lineHeight: CGFloat {
            switch self {
            case .display, .titleL: 1.15
            case .titleM, .titleS, .headline: 1.25
            case .bodyL: 1.6
            case .body, .bodyS: 1.55
            case .bodyXS, .caption: 1.5
            case .captionS, .micro, .kicker: 1.45
            case .transliterationL: 1.35
            }
        }

        /// Letter spacing in em.
        public var trackingEm: CGFloat {
            switch self {
            case .display, .titleL: -0.02
            case .titleM, .titleS, .headline: -0.01
            case .kicker: 0.06
            default: 0
            }
        }

        public var isUppercase: Bool { self == .kicker }

        /// The weight the prototype uses unless the caller asks for another (03 §3.2 gives ranges for the body styles).
        public var defaultWeight: UsoolFonts.SansWeight {
            switch self {
            case .display, .titleL, .titleM, .titleS, .headline: .extrabold
            case .bodyL, .body, .bodyS, .bodyXS, .caption, .captionS: .regular
            case .micro, .kicker: .bold
            case .transliterationL: .semibold
            }
        }

        /// The system style this one scales with.
        public var relativeTo: Font.TextStyle {
            switch self {
            case .display: .largeTitle
            case .titleL: .title
            case .titleM: .title2
            case .titleS: .title3
            case .headline: .headline
            case .bodyL, .body: .body
            case .bodyS: .callout
            case .bodyXS: .subheadline
            case .caption: .footnote
            case .captionS, .micro, .kicker: .caption
            case .transliterationL: .title2
            }
        }
    }

    /// Arabic styles (03 §3.3), all Amiri.
    public enum ArabicStyle: CaseIterable, Sendable {
        case quran, l, m, s

        public var size: CGFloat {
            switch self {
            case .quran: 26
            case .l: 28
            case .m: 24
            case .s: 22
            }
        }

        public var lineHeight: CGFloat { self == .quran ? 1.9 : 1.6 }

        public var relativeTo: Font.TextStyle {
            switch self {
            case .quran, .l: .title
            case .m: .title2
            case .s: .title3
            }
        }
    }

    // MARK: Fonts

    public static func font(_ style: Style, weight: UsoolFonts.SansWeight? = nil, italic: Bool = false) -> Font {
        UsoolFonts.register()
        let name = UsoolFonts.sansName(weight ?? style.defaultWeight, italic: italic)
        return .custom(name, size: style.size, relativeTo: style.relativeTo)
    }

    public static func arabic(_ style: ArabicStyle, bold: Bool = false) -> Font {
        UsoolFonts.register()
        return .custom(UsoolFonts.arabicName(bold: bold), size: style.size, relativeTo: style.relativeTo)
    }

    public static var display: Font { font(.display) }
    public static var titleL: Font { font(.titleL) }
    public static var titleM: Font { font(.titleM) }
    public static var titleS: Font { font(.titleS) }
    public static var headline: Font { font(.headline) }
    public static var bodyL: Font { font(.bodyL) }
    public static var body: Font { font(.body) }
    public static var bodyS: Font { font(.bodyS) }
    public static var bodyXS: Font { font(.bodyXS) }
    public static var caption: Font { font(.caption) }
    public static var captionS: Font { font(.captionS) }
    public static var micro: Font { font(.micro) }
    public static var kicker: Font { font(.kicker) }
    public static var arabicQuran: Font { arabic(.quran) }
    public static var arabicL: Font { arabic(.l) }
    public static var arabicM: Font { arabic(.m) }
    public static var arabicS: Font { arabic(.s) }

    // MARK: Spacing helpers (base values at the default text size; views scale them with `@ScaledMetric`)

    /// `lineHeight × size`: the distance between two baselines, applied with `.usoolLineHeight(_:)`, which uses
    /// iOS 26's `lineHeight(.exact(points:))`. `.lineSpacing` is not used for Latin text: it is added on top of the
    /// font's own line (about 1.26 em for Plus Jakarta Sans), so it can never reach a line height the font already
    /// exceeds and it overshoots the rest.
    public static func lineHeightPoints(_ style: Style) -> CGFloat { style.lineHeight * style.size }

    /// `em × size`, applied with `.tracking`.
    public static func tracking(_ style: Style) -> CGFloat { style.trackingEm * style.size }

    /// The extra line spacing Amiri needs so tashkeel never collides (03 §3.3, CLAUDE.md gotchas).
    public static func arabicLineSpacing(_ style: ArabicStyle) -> CGFloat { (style.lineHeight - 1) * style.size }
}
