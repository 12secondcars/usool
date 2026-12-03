import SwiftUI
import UsoolDesign

/// Where a lesson sends the reader next.
public enum NextLessonDestination: Equatable, Sendable {
    /// The lesson has no check-in: go to the next lesson, named by its title.
    case next(title: String)
    /// The lesson has a check-in: "Check your understanding".
    case checkIn
    /// The last lesson of the path: back to the path.
    case endOfPath
}

/// The green button at the foot of a lesson, with an optional "Previous: ..." link under it. The view decides only
/// the wording; the app decides where each action goes.
public struct NextLessonButton: View {
    private let destination: NextLessonDestination
    private let previousTitle: String?
    private let onContinue: () -> Void
    private let onPrevious: () -> Void

    public init(
        _ destination: NextLessonDestination,
        previousTitle: String? = nil,
        onContinue: @escaping () -> Void,
        onPrevious: @escaping () -> Void = {}
    ) {
        self.destination = destination
        self.previousTitle = previousTitle
        self.onContinue = onContinue
        self.onPrevious = onPrevious
    }

    var title: String {
        switch destination {
        case .next(let title): String(localized: "Next: \(title)", bundle: .module)
        case .checkIn: String(localized: "Check your understanding", bundle: .module)
        case .endOfPath: String(localized: "Stage complete: back to the path", bundle: .module)
        }
    }

    var previousText: String? {
        previousTitle.map { String(localized: "Previous: \($0)", bundle: .module) }
    }

    func continueTapped() { onContinue() }
    func previousTapped() { onPrevious() }

    public var body: some View {
        VStack(spacing: UsoolSpace.scale[2]) {
            VerbatimPillButton(title: title, action: continueTapped)
            if let previousText {
                InlineLinkButton(title: previousText, style: .bodyS, alignment: .center, action: previousTapped)
            }
        }
    }
}

#if DEBUG
#Preview("Next lesson") {
    NextLessonButton(.next(title: "Ghusl, the ritual bath"), onContinue: {})
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("Check-in") {
    NextLessonButton(.checkIn, onContinue: {})
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("End of path, with previous") {
    NextLessonButton(.endOfPath, previousTitle: "Family, kin and neighbors", onContinue: {}, onPrevious: {})
        .padding(22)
        .background(UsoolColor.Brand.white)
}

#Preview("Long title, AX5") {
    ScrollView {
        NextLessonButton(.next(title: "Trusting God when things are hard and you feel alone"), onContinue: {})
            .padding(22)
    }
    .background(UsoolColor.Brand.white)
    .dynamicTypeSize(.accessibility5)
}
#endif
