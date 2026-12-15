import SwiftUI
import Testing
import UsoolDesign
@testable import UsoolUI

@MainActor
@Suite("WordSetHeader")
struct WordSetHeaderTests {
    private typealias Samples = PreviewSamples
    private let locale = Locale(identifier: "en_CA")
    private var dimension: String { Samples.wordSetDimension }

    private func header(count: Int = Samples.wordSetCount) -> WordSetHeader {
        WordSetHeader(name: Samples.wordSetName, dimension: Samples.wordSetDimension, count: count)
    }

    @Test func defaultAndAX3AndAX5() {
        assertSnapshot(
            of: header().padding(20), name: "wordsetheader", sizes: [.standard, .ax3, .ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test func oneWord() {
        assertSnapshot(
            of: header(count: 1).padding(20), name: "wordsetheader_one", sizes: [.standard, .ax3, .ax5],
            devices: [.iPhone17, .iPhoneSE]
        )
    }

    @Test("G2-13 the count is an input, never a literal: it is shown and spoken as given, with a correct plural")
    func countIsAnInput() {
        let count = Samples.wordSetCount
        #expect(header().countText(locale: locale) == "\(count)\u{00A0}words")
        #expect(header(count: count + 9).countText(locale: locale) == "\(count + 9)\u{00A0}words")
        #expect(header(count: 1).countText(locale: locale) == "1\u{00A0}word")
        #expect(header(count: 0).countText(locale: locale) == "0\u{00A0}words")
        let next = header(count: count + 1).detailText(locale: locale)
        #expect(next == "\(dimension)\u{00A0}· \(count + 1)\u{00A0}words")
    }

    @Test("G2-13 the eye reads the dimension, a middle dot and the count; VoiceOver reads a comma instead")
    func detail() {
        let count = Samples.wordSetCount
        #expect(header().detailText(locale: locale) == "\(dimension)\u{00A0}· \(count)\u{00A0}words")
        #expect(header().spokenDetail(locale: locale) == "\(dimension), \(count)\u{00A0}words")
        #expect(header(count: 1).spokenDetail(locale: locale) == "\(dimension), 1\u{00A0}word")
    }

    @Test("A11Y-2 the set's name is the heading and nothing else is; the detail is read in words")
    func headerTrait() {
        let attachments = ViewReflection.attachments(in: header())
        #expect(attachments.filter { $0.has(.isHeader) }.count == 1)
        #expect(attachments.flatMap(\.labels) == ["\(dimension), \(Samples.wordSetCount)\u{00A0}words"])
        // Positive control: the reader sees a header trait when there is one.
        let control = ViewReflection.attachments(in: Text(verbatim: "x").accessibilityAddTraits(.isHeader))
        #expect(control.contains { $0.has(.isHeader) })
    }

    @Test("A11Y-3 the name comes first, then the detail")
    func readingOrder() {
        let strings = ViewReflection.texts(in: header()).map(\.string)
        let name = strings.firstIndex(of: Samples.wordSetName)
        let detail = strings.firstIndex(of: "\(dimension)\u{00A0}· \(Samples.wordSetCount)\u{00A0}words")
        #expect(name != nil && detail != nil && (name ?? 0) < (detail ?? 0), "\(strings)")
    }

    @Test("G2-13 the name and the detail share a line at the default size and stack from the accessibility sizes")
    func stacking() {
        #expect(!WordSetHeader.alwaysStacked(for: .large))
        #expect(WordSetHeader.alwaysStacked(for: .accessibility1))
        let oneLine = LayoutMeasure.size(of: UsoolText(verbatim: Samples.wordSetName, style: .titleS), width: 335)
        let both = LayoutMeasure.size(of: header(), width: 335)
        #expect(both.height < oneLine.height * 1.5, "\(both.height) vs \(oneLine.height)")
        let stacked = LayoutMeasure.size(of: header(), width: 335, textSize: .accessibility3)
        let single = LayoutMeasure.size(
            of: UsoolText(verbatim: Samples.wordSetName, style: .titleS), width: 335, textSize: .accessibility3
        )
        #expect(stacked.height > single.height * 1.4, "\(stacked.height) vs \(single.height)")
    }
}
