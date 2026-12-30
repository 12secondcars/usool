import SwiftUI
import UIKit
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("ZakatCalculator")
struct ZakatCalculatorTests {
    private static let locale = Locale(identifier: "en_CA")

    /// A stand-in for the domain function: it only picks a state by amount. No nisab and no rate lives in UsoolUI.
    private static func stub(_ value: Decimal) -> ZakatCalculatorResult {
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
                state: .belowNisab, headline: PreviewSamples.zakatHeadBelow, due: 0, note: PreviewSamples.zakatNoteBelow
            )
        }
    }

    private static let texts = ZakatCalculator.Texts(title: PreviewSamples.zakatTitle, hint: PreviewSamples.zakatHint)

    private func calculator(_ amount: String) -> some View {
        ZakatCalculator(
            texts: Self.texts, currencyCode: "CAD", initialAmount: amount, drawsStaticField: true, result: Self.stub
        )
    }

    /// The field's input has no tracking in the frame, so the stand-in must be as wide as plain `Text` at 0.
    @Test func standInFieldHasNoTracking() {
        UsoolFonts.register()
        func width(_ view: some View) -> CGFloat {
            let host = UIHostingController(rootView: view.fixedSize().environment(\.dynamicTypeSize, .large))
            return host.sizeThatFits(in: CGSize(width: 10_000, height: 10_000)).width
        }
        let sample = "20000 Hanafi five fi fl"
        let plain = width(
            Text(verbatim: sample).font(UsoolFont.font(.titleS, weight: .bold)).foregroundStyle(UsoolColor.Text.primary)
        )
        #expect(abs(width(ZakatCalculator.standIn(sample)) - plain) < 0.05)
    }

    @Test func aboveBothResult() {
        assertSnapshot(of: calculator("20000").padding(20), name: "zakat_above")
    }

    @Test func betweenSilverAndGoldResult() {
        assertSnapshot(of: calculator("8000").padding(20), name: "zakat_between")
    }

    @Test func belowNisabResult() {
        assertSnapshot(of: calculator("500").padding(20), name: "zakat_below")
    }

    @Test func invalidInputShowsAnErrorThatIsNotJustColour() {
        assertSnapshot(of: calculator("").padding(20), name: "zakat_error")
    }

    @Test func resultAtAX5OnBothPhones() {
        assertSnapshot(
            of: calculator("8000").padding(20), name: "zakat_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func errorAtAX5OnBothPhones() {
        assertSnapshot(
            of: calculator("").padding(20), name: "zakat_error_ax5", sizes: [.ax5], devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G1-44 the field takes digits and one decimal separator only")
    func sanitiseKeepsDigitsAndOneSeparator() {
        let locale = Self.locale
        #expect(ZakatInput.sanitised("12a3", locale: locale) == "123")
        #expect(ZakatInput.sanitised("1.2.3", locale: locale) == "1.23")
        #expect(ZakatInput.sanitised("-5", locale: locale) == "5")
        #expect(ZakatInput.sanitised("1,000", locale: locale) == "1000")
        #expect(ZakatInput.sanitised("  8 000 ", locale: locale) == "8000")
        #expect(ZakatInput.sanitised(".", locale: locale) == ".")
    }

    @Test("G1-44 the separator follows the locale")
    func commaLocale() {
        let french = Locale(identifier: "fr_CA")
        #expect(ZakatInput.sanitised("1,5", locale: french) == "1,5")
        #expect(ZakatInput.sanitised("1,5,6", locale: french) == "1,56")
        #expect(ZakatInput.value("1,5", locale: french) == Decimal(string: "1.5"))
    }

    @Test("G1-44 typing character by character ends with the same value as pasting")
    func typingSequence() {
        var text = ""
        for character in "8,0a00.5" {
            text = ZakatInput.sanitised(text + String(character), locale: Self.locale)
        }
        #expect(text == "8000.5")
        #expect(ZakatInput.value(text, locale: Self.locale) == Decimal(string: "8000.5"))
    }

    @Test("G1-44 an empty field or a lone separator is invalid, zero is valid")
    func validity() {
        #expect(ZakatInput.value("", locale: Self.locale) == nil)
        #expect(ZakatInput.value(".", locale: Self.locale) == nil)
        #expect(ZakatInput.value("0", locale: Self.locale) == 0)
        #expect(ZakatInput.value("8000", locale: Self.locale) == 8000)
    }

    @Test func absurdlyLongInputIsCapped() {
        let long = String(repeating: "9", count: 40)
        #expect(ZakatInput.sanitised(long, locale: Self.locale).count == ZakatInput.maximumDigits)
    }

    @Test("G1-44 the field asks for the decimal pad")
    func decimalPad() {
        #expect(ZakatCalculator.keyboard == .decimalPad)
    }

    @Test("G1-44 the result is asked of the caller with the typed value, nothing is computed here")
    func resultClosureReceivesTheValue() {
        var asked: [Decimal] = []
        let view = ZakatCalculator(texts: Self.texts, currencyCode: "CAD", initialAmount: "1234.5") { value in
            asked.append(value)
            return Self.stub(value)
        }
        _ = view.outcome(for: "1234.5", locale: Self.locale)
        #expect(asked == [Decimal(string: "1234.5")!])
    }

    @Test("G1-44 an invalid field asks for nothing and shows the error")
    func invalidAsksForNothing() {
        var asked = 0
        let view = ZakatCalculator(texts: Self.texts, currencyCode: "CAD", initialAmount: "") { value in
            asked += 1
            return Self.stub(value)
        }
        #expect(view.outcome(for: "", locale: Self.locale) == .invalid)
        #expect(asked == 0)
    }

    @Test("G1-44 the due amount is formatted as currency in the given code")
    func dueFormatting() {
        #expect(ZakatCalculator.formatted(500, code: "CAD", locale: Self.locale) == "$500.00")
        #expect(ZakatCalculator.formatted(0, code: "CAD", locale: Self.locale) == "$0.00")
    }

    @Test("A11Y-3 every result state carries its own headline text, so colour is never the signal")
    func statesAreNamed() {
        for amount in [Decimal(20_000), 8_000, 500] {
            #expect(!Self.stub(amount).headline.isEmpty)
        }
        #expect(ZakatCalculatorResult.State.allCases.count == 3)
    }
}
