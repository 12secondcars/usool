import SwiftUI
import UsoolDesign
import UsoolUI

/// The Words tab (G3-15, PRD 6.14, prototype/Words.dc.html): the count line, "Words", the intro, the card to the 99
/// Names, then the three sets, each a `WordSetHeader` over a `BorderedList` of `WordCard`s. A lesson's word link lands
/// here: the list scrolls to the word, tints it for a moment and moves VoiceOver to it.
struct WordsView: View {
    static let highlightSeconds: Double = 2.5

    @State private var model: WordsModel
    private let content: WordsContent
    private let focus: String?
    private let onFocusHandled: () -> Void
    private let openNames: () -> Void
    @AccessibilityFocusState private var focusedWord: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        model: WordsModel, content: WordsContent, focus: String?, onFocusHandled: @escaping () -> Void,
        openNames: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.content = content
        self.focus = focus
        self.onFocusHandled = onFocusHandled
        self.openNames = openNames
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[9]) {
                    header
                    NamesEntryCard(
                        arabic: model.namesArabic, title: model.namesTitle, caption: content.namesCaption,
                        onOpen: openNames
                    )
                    ForEach(model.sets) { set in
                        VStack(alignment: .leading, spacing: UsoolSpace.scale[4]) {
                            WordSetHeader(
                                name: content.setName(set.dimension), dimension: content.dimension(set.dimension),
                                count: set.words.count
                            )
                            BorderedList(inset: UsoolSpace.scale[7]) {
                                ForEach(set.words) { word in
                                    WordCard(
                                        transliteration: word.translit, english: word.english, arabic: word.arabic,
                                        definition: word.definition, isHighlighted: model.highlighted == word.id
                                    )
                                    .id(word.id)
                                    .accessibilityFocused($focusedWord, equals: word.id)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, UsoolSpace.scale[10])
                .padding(.top, UsoolSpace.scale[4])
                .padding(.bottom, UsoolSpace.scale[12])
            }
            .background(UsoolColor.Surface.canvas.ignoresSafeArea())
            .toolbarVisibility(.hidden, for: .navigationBar)
            .accessibilityIdentifier("tab.words")
            .task(id: focus) { land(on: focus, proxy: proxy) }
            // Its own task: landing consumes `focus`, which would cancel a wait inside the task above.
            .task(id: model.highlighted) {
                guard model.highlighted != nil else { return }
                try? await Task.sleep(for: .seconds(Self.highlightSeconds))
                guard !Task.isCancelled else { return }
                model.clearHighlight()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: UsoolSpace.scale[2]) {
            UsoolText(
                verbatim: content.kicker(count: model.sets.reduce(0) { $0 + $1.words.count }), style: .caption,
                weight: .semibold, color: UsoolColor.Text.muted
            )
            UsoolText(verbatim: content.title, style: .titleL)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHeading(.h1)
            UsoolText(verbatim: content.intro, style: .bodyXS, color: UsoolColor.Text.secondary, lineHeight: .declared)
                .padding(.top, UsoolSpace.scale[2])
        }
    }

    /// Scrolls to the word a link asked for, tints it and moves VoiceOver to it; the tint clears after
    /// `highlightSeconds`.
    private func land(on wordId: String?, proxy: ScrollViewProxy) {
        guard let wordId else { return }
        onFocusHandled()
        guard let target = model.land(on: wordId) else { return }
        if reduceMotion {
            proxy.scrollTo(target, anchor: .center)
        } else {
            withAnimation(.easeInOut(duration: UsoolMotion.base)) { proxy.scrollTo(target, anchor: .center) }
        }
        focusedWord = target
    }
}
