import SwiftUI
import UsoolDesign

/// The tour's last stop: a heading ("Your first three lessons") over a short list of lessons, each a numbered row
/// that is one button. Values in, closures out: the caller passes the heading and, for each lesson, its whole title
/// (from the content pack) and what happens when it is tapped. Nothing here knows which profile it is showing or
/// how many lessons there are; rows are numbered from 1 in the order given. An empty list draws nothing.
public struct TourStartList: View {
    public struct Lesson {
        public let title: String
        public let action: () -> Void

        public init(title: String, action: @escaping () -> Void) {
            self.title = title
            self.action = action
        }
    }

    static var cornerRadius: CGFloat { UsoolRadius.m }
    /// The touch-target minimum. The frame's row is 48 pt as drawn (46 plus its 1 pt borders, content-box).
    static var minimumHeight: CGFloat { 44 }
    static var headingTraits: AccessibilityTraits { .isHeader }

    private let heading: String
    private let lessons: [Lesson]
    @Environment(\.locale) private var locale

    public init(heading: String, lessons: [Lesson]) {
        self.heading = heading
        self.lessons = lessons
    }

    var isEmpty: Bool { lessons.isEmpty }

    var rowNumbers: [Int] { lessons.indices.map { $0 + 1 } }

    /// Runs the closure of the row at `index` (0-based); an index that is not a row does nothing.
    func open(_ index: Int) {
        guard lessons.indices.contains(index) else { return }
        lessons[index].action()
    }

    /// The row's place in the list, read after its title: "1 of 3".
    static func spokenValue(number: Int, count: Int, locale: Locale) -> String {
        String(localized: "\(number) of \(count)", bundle: .module, locale: locale)
    }

    public var body: some View {
        if !isEmpty {
            VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                UsoolText(verbatim: heading, style: .kicker, color: UsoolColor.Gold.s700)
                    .accessibilityAddTraits(Self.headingTraits)
                ForEach(Array(lessons.enumerated()), id: \.offset) { index, lesson in
                    Button(
                        action: { open(index) },
                        label: { TourStartListRowContent(number: index + 1, title: lesson.title) }
                    )
                    .buttonStyle(PressableSurfaceStyle(cornerRadius: Self.cornerRadius))
                    .accessibilityLabel(lesson.title)
                    .accessibilityValue(Self.spokenValue(number: index + 1, count: lessons.count, locale: locale))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct TourStartListRowContent: View {
    let number: Int
    let title: String
    // The frame's badge is 26 pt; no token is 26, and 24 and 28 are equally near, so the badge is 28.
    @ScaledMetric(relativeTo: .body) private var badge = UsoolSpace.scale[12]
    // The frame's chevron: a 16 pt box holding a 4 by 8 pt stroke (TourBody.dc.html:183).
    @ScaledMetric(relativeTo: .body) private var chevronBox = UsoolSpace.scale[8]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var numberBadge: some View {
        UsoolText(verbatim: String(number), style: .caption, weight: .extrabold, color: UsoolColor.Text.onDark)
            .frame(width: badge, height: badge)
            .background(Circle().fill(UsoolColor.Green.s700))
            .accessibilityHidden(true)
    }

    private var titleText: some View {
        UsoolText(verbatim: title, style: .bodyS, weight: .bold)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var chevron: some View {
        TourChevron()
            .stroke(UsoolColor.Green.s700, style: TourChevron.stroke(box: chevronBox))
            .frame(width: chevronBox, height: chevronBox)
            .accessibilityHidden(true)
    }

    /// One layout decision: at accessibility sizes the number sits above the title, so a long word keeps the width
    /// the badge would otherwise take (measured: "dimensions" does not fit beside it at AX5 on a 375 pt phone).
    @ViewBuilder private var rowContent: some View {
        if typeSize.isAccessibilitySize {
            HStack(spacing: UsoolSpace.scale[5]) {
                VStack(alignment: .leading, spacing: UsoolSpace.scale[3]) {
                    numberBadge
                    titleText
                }
                chevron
            }
        } else {
            HStack(spacing: UsoolSpace.scale[5]) {
                numberBadge
                titleText
                chevron
            }
        }
    }

    var body: some View {
        rowContent
            .padding(.horizontal, UsoolSpace.scale[5])
            .padding(.vertical, UsoolSpace.scale[3])
            .frame(maxWidth: .infinity, minHeight: TourStartList.minimumHeight, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: TourStartList.cornerRadius, style: .continuous)
                    .fill(UsoolColor.Surface.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TourStartList.cornerRadius, style: .continuous)
                    .strokeBorder(UsoolColor.Border.default, lineWidth: 1)
            )
    }
}

/// The frame's chevron: the path `M9 6l6 6-6 6` in a 24 unit box, stroke 2, round caps and joins, drawn in whatever
/// box it is given (the frame draws the 24 unit box at 16 pt).
struct TourChevron: Shape {
    static let boxUnits: CGFloat = 24
    static let strokeUnits: CGFloat = 2

    static func stroke(box: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: strokeUnits * box / boxUnits, lineCap: .round, lineJoin: .round)
    }

    func path(in rect: CGRect) -> Path {
        let unit = min(rect.width, rect.height) / Self.boxUnits
        func point(_ across: CGFloat, _ down: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + across * unit, y: rect.minY + down * unit)
        }
        var path = Path()
        path.move(to: point(9, 6))
        path.addLine(to: point(15, 12))
        path.addLine(to: point(9, 18))
        return path
    }
}

/// A row in a fixed state (previews and snapshots).
struct TourStartListRowFace: View {
    let number: Int
    let count: Int
    let title: String
    let isPressed: Bool

    var body: some View {
        PressableSurfaceChrome(cornerRadius: TourStartList.cornerRadius, isPressed: isPressed) {
            TourStartListRowContent(number: number, title: title)
        }
    }
}

#if DEBUG
#Preview("New Muslim profile") {
    TourStartList.sample(profile: 0).padding(UsoolSpace.scale[10]).background(UsoolColor.Surface.canvas)
}

#Preview("A few months in") {
    TourStartList.sample(profile: 1).padding(UsoolSpace.scale[10]).background(UsoolColor.Surface.canvas)
}

#Preview("Rebuilding basics") {
    TourStartList.sample(profile: 2).padding(UsoolSpace.scale[10]).background(UsoolColor.Surface.canvas)
}

#Preview("Row pressed") {
    TourStartListRowFace(
        number: 1, count: 3, title: OnboardingSamples.tourProfiles[0].startTitles[0], isPressed: true
    )
    .padding(UsoolSpace.scale[10])
    .background(UsoolColor.Surface.canvas)
}

#Preview("AX3") {
    ScrollView {
        TourStartList.sample(profile: 0).padding(UsoolSpace.scale[10])
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility3)
}

#Preview("AX5") {
    ScrollView {
        TourStartList.sample(profile: 1).padding(UsoolSpace.scale[10])
    }
    .background(UsoolColor.Surface.canvas)
    .dynamicTypeSize(.accessibility5)
}
#endif
