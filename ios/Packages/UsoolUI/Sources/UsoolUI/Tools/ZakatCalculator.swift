import SwiftUI
import UIKit
import UsoolDesign

/// What the caller says about one amount: which of the three situations it is, the headline and note to show, and
/// the zakah due. UsoolUI only styles and formats it; the sum, the nisab and the rate belong to the caller.
public struct ZakatCalculatorResult: Equatable, Sendable {
    public enum State: CaseIterable, Sendable {
        /// Above the gold and the silver nisab (green).
        case aboveBoth
        /// Above silver, below gold: scholars differ (gold tint).
        case betweenSilverAndGold
        /// Below both: nothing is owed (grey).
        case belowNisab
    }

    public let state: State
    public let headline: String
    public let due: Decimal
    public let note: String

    public init(state: State, headline: String, due: Decimal, note: String) {
        self.state = state
        self.headline = headline
        self.due = due
        self.note = note
    }
}

/// The rules of the amount field: digits and one decimal separator (the locale's), nothing else.
enum ZakatInput {
    /// More digits than any real balance; keeps the number inside what `Decimal` and the screen can hold.
    static let maximumDigits = 15

    /// `raw` with everything but digits and the first decimal separator removed, at most `maximumDigits` digits.
    static func sanitised(_ raw: String, locale: Locale) -> String {
        let separator = Character(locale.decimalSeparator ?? ".")
        var result = ""
        var digits = 0
        var hasSeparator = false
        for character in raw {
            if character.isASCII, character.isNumber {
                guard digits < maximumDigits else { continue }
                result.append(character)
                digits += 1
            } else if character == separator, !hasSeparator {
                result.append(character)
                hasSeparator = true
            }
        }
        return result
    }

    /// The typed amount, or nil when the field is empty or holds no digit (a lone separator).
    static func value(_ text: String, locale: Locale) -> Decimal? {
        let cleaned = sanitised(text, locale: locale)
        guard cleaned.contains(where: \.isNumber) else { return nil }
        let separator = locale.decimalSeparator ?? "."
        let plain = cleaned.replacingOccurrences(of: separator, with: ".")
        return Decimal(string: plain, locale: Locale(identifier: "en_US_POSIX"))
    }
}

/// "Try it with a number": a decimal-pad amount field and, under it, the result for that amount in one of three
/// styled states. The result comes from the `result` closure the caller supplies (the feature layer connects the
/// domain function), so this view contains no zakah arithmetic, no nisab figure and no rate. An empty or
/// unreadable field shows an error with an icon and words, never colour alone, and asks the closure nothing.
public struct ZakatCalculator: View {
    /// Copy that belongs to the lesson, passed in so no wording lives in this view.
    public struct Texts: Sendable {
        public let title: String
        public let hint: String

        public init(title: String, hint: String) {
            self.title = title
            self.hint = hint
        }
    }

    enum Outcome: Equatable {
        case invalid
        case result(ZakatCalculatorResult)
    }

    static let keyboard: UIKeyboardType = .decimalPad

    private let texts: Texts
    private let currencyCode: String
    private let result: (Decimal) -> ZakatCalculatorResult
    /// ImageRenderer cannot draw a text field, so snapshots draw the same chrome with plain text instead.
    let drawsStaticField: Bool
    @State private var text: String
    @FocusState private var isFocused: Bool
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - initialAmount: what the field starts with, typed as the user would.
    ///   - result: asked for each valid amount.
    public init(
        texts: Texts,
        currencyCode: String,
        initialAmount: String,
        result: @escaping (Decimal) -> ZakatCalculatorResult
    ) {
        self.init(
            texts: texts, currencyCode: currencyCode, initialAmount: initialAmount, drawsStaticField: false,
            result: result
        )
    }

    init(
        texts: Texts,
        currencyCode: String,
        initialAmount: String,
        drawsStaticField: Bool,
        result: @escaping (Decimal) -> ZakatCalculatorResult
    ) {
        self.texts = texts
        self.currencyCode = currencyCode
        self.result = result
        self.drawsStaticField = drawsStaticField
        _text = State(initialValue: initialAmount)
    }

    static func formatted(_ amount: Decimal, code: String, locale: Locale) -> String {
        amount.formatted(.currency(code: code).locale(locale))
    }

    func outcome(for text: String, locale: Locale) -> Outcome {
        guard let value = ZakatInput.value(text, locale: locale) else { return .invalid }
        return .result(result(value))
    }

    private static func fill(_ state: ZakatCalculatorResult.State) -> Color {
        switch state {
        case .aboveBoth: UsoolColor.Surface.greenTint
        case .betweenSilverAndGold: UsoolColor.Surface.goldTint
        case .belowNisab: UsoolColor.Surface.muted
        }
    }

    private static func ink(_ state: ZakatCalculatorResult.State) -> Color {
        switch state {
        case .aboveBoth: UsoolColor.Green.s900
        case .betweenSilverAndGold: UsoolColor.Gold.s900
        case .belowNisab: UsoolColor.Text.body
        }
    }

    /// The snapshot stand-in for the field's text. Same font and colour as the real `TextField` (one shared modifier),
    /// and no tracking, because the frame's input has none (`Zakat.dc.html:58`).
    static func standIn(_ text: String) -> some View {
        Text(verbatim: text).fieldTextStyle()
    }

    private func field(isInvalid: Bool) -> some View {
        Group {
            if drawsStaticField {
                Self.standIn(text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                TextField(text: $text, axis: .vertical) { Text(verbatim: texts.title) }
                    .lineLimit(1...4)
                    // A vertical-axis field keeps the height it measured at the previous text size when the size
                    // changes back (62 pt for 24 pt, found by the audit's Dynamic Type check, G2-77). A new identity
                    // per size makes it measure again. A plain single-line field is flagged "Text clipped" instead.
                    .id(dynamicTypeSize)
                    .keyboardType(Self.keyboard)
                    .fieldTextStyle()
                    .focused($isFocused)
                    .onChange(of: text) { _, new in
                        let cleaned = ZakatInput.sanitised(new, locale: locale)
                        if cleaned != new { text = cleaned }
                    }
                    .toolbar {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button(String(localized: "Done", bundle: .module)) { isFocused = false }
                        }
                    }
                    .accessibilityLabel(Text(verbatim: texts.title))
                    .accessibilityHint(Text(verbatim: texts.hint))
            }
        }
        .padding(.horizontal, UsoolSpace.scale[7])
        .frame(maxWidth: .infinity, minHeight: UsoolSpace.scale[15], alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous).fill(UsoolColor.Surface.canvas))
        .overlay(
            RoundedRectangle(cornerRadius: UsoolRadius.m, style: .continuous)
                .strokeBorder(
                    isInvalid ? UsoolColor.Feedback.wrongBorder : UsoolColor.Border.default,
                    lineWidth: isInvalid ? 2 : 1
                )
        )
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
    }

    private var errorView: some View {
        HStack(alignment: .top, spacing: UsoolSpace.scale[4]) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(UsoolColor.Feedback.wrongBorder)
                .accessibilityHidden(true)
            UsoolText(
                "Enter your savings as a number to see the result.", style: .captionS, weight: .semibold,
                color: UsoolColor.Text.primary, lineHeight: .declared
            )
        }
        .padding(UsoolSpace.scale[7])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(UsoolColor.Feedback.wrongFill)
        )
        .accessibilityElement(children: .combine)
    }

    private func resultView(_ outcome: ZakatCalculatorResult) -> some View {
        let due = Self.formatted(outcome.due, code: currencyCode, locale: locale)
        return VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            UsoolText(verbatim: outcome.headline, style: .caption, weight: .extrabold, color: Self.ink(outcome.state))
            UsoolText(verbatim: due, style: .titleL, color: Self.ink(outcome.state))
            UsoolText(
                verbatim: outcome.note, style: .captionS, weight: .regular, color: Self.ink(outcome.state),
                lineHeight: .declared
            )
        }
        .padding(UsoolSpace.scale[7])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: UsoolRadius.l, style: .continuous).fill(Self.fill(outcome.state)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(outcome.headline). \(due). \(outcome.note)"))
    }

    public var body: some View {
        let current = outcome(for: text, locale: locale)
        Card {
            UsoolText(verbatim: texts.title, style: .body, weight: .extrabold)
                .accessibilityHidden(!drawsStaticField)
            UsoolText(verbatim: texts.hint, style: .captionS, color: UsoolColor.Text.muted, lineHeight: .declared)
                .accessibilityHidden(!drawsStaticField)
            field(isInvalid: current == .invalid)
            switch current {
            case .invalid: errorView
            case .result(let outcome): resultView(outcome)
            }
        }
    }
}

#if DEBUG
/// A stand-in that only picks a state by size so previews show every result. It is not the zakah rule.
private func previewResult(_ value: Decimal) -> ZakatCalculatorResult {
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

private let previewTexts = ZakatCalculator.Texts(title: PreviewSamples.zakatTitle, hint: PreviewSamples.zakatHint)

#Preview("Above both") {
    ZakatCalculator(texts: previewTexts, currencyCode: "CAD", initialAmount: "20000", result: previewResult)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Between silver and gold") {
    ZakatCalculator(texts: previewTexts, currencyCode: "CAD", initialAmount: "8000", result: previewResult)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Below the nisab") {
    ZakatCalculator(texts: previewTexts, currencyCode: "CAD", initialAmount: "500", result: previewResult)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("Error, empty field") {
    ZakatCalculator(texts: previewTexts, currencyCode: "CAD", initialAmount: "", result: previewResult)
        .padding(20)
        .background(UsoolColor.Surface.canvas)
}

#Preview("AX5") {
    ScrollView {
        ZakatCalculator(texts: previewTexts, currencyCode: "CAD", initialAmount: "8000", result: previewResult)
            .padding(20)
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif

private extension View {
    /// The amount field's text: `titleS` bold, primary ink, no tracking. Used by the real `TextField` and by its
    /// snapshot stand-in so the two cannot drift apart.
    func fieldTextStyle() -> some View {
        font(UsoolFont.font(.titleS, weight: .bold)).foregroundStyle(UsoolColor.Text.primary)
    }
}
