#if DEBUG
import SwiftUI
import UsoolDesign

/// The one sample choice the generator cannot make: when several lesson titles tie for the most characters, the
/// longest title is the one that renders widest in the app's own title face (`LessonRow`: `bodyS`, semibold), because
/// width is what a row has to hold, not the character count.
extension PathSample {
    /// How wide `title` draws on one line, in points, at the default text size.
    @MainActor
    static func renderedWidth(of title: String) -> CGFloat {
        let renderer = ImageRenderer(
            content: UsoolText(verbatim: title, style: .bodyS, weight: .semibold).fixedSize()
        )
        return renderer.uiImage?.size.width ?? 0
    }

    /// The widest of the tied candidates; the first (file order) wins a tie of widths too.
    @MainActor
    static func widest(of candidates: [PathSampleTitle]) -> PathSampleTitle? {
        candidates.reduce(nil) { (best: PathSampleTitle?, next) in
            guard let best else { return next }
            return renderedWidth(of: next.title) > renderedWidth(of: best.title) ? next : best
        }
    }

    /// The longest lesson title in content/lessons/*.md with its own stage's number, position and lesson count: most
    /// characters, and of those the widest when rendered.
    @MainActor
    static let longestLesson = widest(of: longestLessonTitleCandidates) ?? longestLessonTitleCandidates[0]

    /// Its title alone.
    @MainActor
    static let longestLessonTitle = longestLesson.title
}
#endif
