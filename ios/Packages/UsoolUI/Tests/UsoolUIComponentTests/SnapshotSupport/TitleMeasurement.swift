import SwiftUI
import UIKit
import UsoolDesign
@testable import UsoolUI

/// How a step title is set: the detailed `StepCard` headline, the compact `StepCard`'s body L extra bold, or the
/// `PrayerStep` heading (title S, declared line height).
enum TitleKind {
    case stepCardDetailed, stepCardCompact, prayerStep
}

/// The width of one word of a real title, set as the component sets it, against the width the component gives the
/// title: the screen width, less the 20 pt around the card in the tests, less the card's padding on both sides.
/// At accessibility sizes both components stack, so the title has the full inner width of the card.
struct TitleMeasurement {
    let lesson: String
    let word: String
    let width: CGFloat
    let available: CGFloat
    let kind: TitleKind
    let size: SnapshotTextSize
    let device: SnapshotDevice

    var fits: Bool { width <= available }

    var description: String {
        "\"\(word)\" (\(lesson), \(kind)) \(width) of \(available) pt at \(size) on \(device.width) pt"
    }

    /// The width of `text` set as a title of this kind at a text size.
    @MainActor static func width(of text: String, kind: TitleKind, at size: DynamicTypeSize) -> CGFloat {
        UsoolFonts.register()
        let label: AnyView
        switch kind {
        case .stepCardDetailed:
            label = AnyView(UsoolText(verbatim: text, style: .headline).fixedSize())
        case .stepCardCompact:
            label = AnyView(UsoolText(verbatim: text, style: .bodyL, weight: .extrabold).fixedSize())
        case .prayerStep:
            label = AnyView(UsoolText(verbatim: text, style: .titleS, lineHeight: .declared).fixedSize())
        }
        let host = UIHostingController(rootView: AnyView(label.environment(\.dynamicTypeSize, size)))
        return host.sizeThatFits(in: CGSize(width: 4000, height: 4000)).width
    }

    @MainActor static func words(
        of step: ContentStep, kind: TitleKind, size: SnapshotTextSize, device: SnapshotDevice
    ) -> [TitleMeasurement] {
        let available = device.width - 40 - 2 * CardVariant.standard.padding
        return step.words.map {
            TitleMeasurement(
                lesson: step.lesson, word: $0, width: width(of: $0, kind: kind, at: size.dynamicType),
                available: available, kind: kind, size: size, device: device
            )
        }
    }
}

/// The width of a level tag ("Essential", "Recommended") as `StepCard` draws it, against the inner width of the card.
/// At accessibility sizes the tag sits on its own row, so it has the whole inner width.
struct TagMeasurement {
    let level: StepLevel
    let width: CGFloat
    let available: CGFloat
    let size: SnapshotTextSize
    let device: SnapshotDevice

    var fits: Bool { width <= available }
    var margin: CGFloat { available - width }

    var description: String {
        "tag \"\(level.label)\" \(width) of \(available) pt (margin \(margin)) at \(size) on \(device.width) pt"
    }

    @MainActor static func of(_ level: StepLevel, size: SnapshotTextSize, device: SnapshotDevice) -> TagMeasurement {
        UsoolFonts.register()
        let tag = Tag(verbatim: level.label, variant: level.tagVariant).fixedSize()
        let host = UIHostingController(rootView: AnyView(tag.environment(\.dynamicTypeSize, size.dynamicType)))
        let width = host.sizeThatFits(in: CGSize(width: 4000, height: 4000)).width
        return TagMeasurement(
            level: level, width: width, available: RenderedTitle.titleWidth(on: device), size: size, device: device
        )
    }
}
