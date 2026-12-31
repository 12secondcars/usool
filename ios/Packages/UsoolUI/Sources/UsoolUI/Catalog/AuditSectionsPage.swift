#if DEBUG
import SwiftUI
import UIKit
import UsoolDesign

/// The page content's coordinate space. A plain constant, so the Sendable geometry closures can read it.
private let auditContentSpace = "auditContent"

/// The catalog page as `CatalogAuditTests` audits it. `performAccessibilityAudit` scrolls a scroll view itself when
/// it wants an element that is partly hidden, then samples the screenshot at the old position, and it measures an
/// element under the navigation bar against the bar's pixels. That made the contrast and clipping findings differ
/// from run to run (frames before and after the audit differed by 10 to 236 pt). So here:
/// - the page cannot be scrolled by a gesture; only the Next section button moves it, with a jump (no
///   animation, no inertia). The audit can still move a scroll view itself, whatever `scrollDisabled` says;
/// - the navigation bar is hidden and the Back and Next section buttons are in a row of the page's own above the
///   scroll view (`AuditControlRow`): the glass bar animates without end, and XCUITest waited about 2 s after each
///   tap on its buttons for the app to idle. The scroll view's frame starts below that row, so the top of the
///   visible area is the row's bottom edge;
/// - one blank screen separates the sections, so a section scrolled to the top stands alone, with nothing half
///   under the bar or half off the bottom edge;
/// - a section taller than the visible area (a long verse at AX3 and AX5) is shown in parts, each a jump, the
///   first with the section's top at the top of the area and the last showing the section's last element, so the
///   audit sees all of it;
/// - a part starts in a gap between two elements, never inside one (`AuditPartPlan`): an element cut by the top
///   edge of the area is measured by the audit as a whole, against the bar's pixels, and fails contrast. The
///   gaps come from the page's own accessibility tree, read once with every section exposed, before the page
///   hides all but the current section from it (it says "Preparing" until then);
/// - the room below the last section is fixed once the page is planned, as tall as everything above it. The audit's
///   Dynamic Type check lays the page out again at other text sizes for a moment, and the content shrinks (at AX5
///   from 4587 to 3204 pt). A scroll view whose content gets shorter than the offset moves the offset back to the
///   end, and never restores it when the content grows again: the last section was audited 853 pt away from where
///   it was read, on a blank screen. Room that does not depend on the text size cannot shrink with it;
/// - only the current section is in the accessibility tree afterwards: the audit scrolls to an off-screen element
///   itself and would judge sections that are not the one shown. Nothing is lazy.
///
/// The button's value is "Section s of S" for a section that fits, and "Section s of S, part p of P" for one that
/// does not. The test presses the button until the value reads the last part of the last section.
struct AuditSectionsPage<Content: View>: View {
    /// The page's identifier (`catalogPage.<name>`). It goes on the scroll view only: an identifier set on the whole
    /// page replaces the identifiers of the control row and its buttons in the accessibility tree.
    let pageIdentifier: String
    @ViewBuilder let content: Content
    @State private var section = 0
    @State private var part = 0
    @State private var sectionCount = 0
    @State private var heights: [Int: CGFloat] = [:]
    /// Where each section starts in the scroll view's content.
    @State private var sectionTops: [Int: CGFloat] = [:]
    /// The painted bands of each section that is shown in parts, read from the pixels (AuditPaintScan).
    @State private var bands: [Int: [AuditPartPlan.Span]] = [:]
    @State private var viewportHeight: CGFloat = 0
    /// Where each section's parts start, in the section's own coordinates; empty until the page has read its tree.
    @State private var plans: [Int: [CGFloat]] = [:]
    @State private var isPlanned = false
    /// The height of the scroll view's content, as it is laid out.
    @State private var contentHeight: CGFloat = 0
    /// The room below the last section once the page is planned; until then, one viewport.
    @State private var fixedTrailingRoom: CGFloat?
    @Environment(\.dismiss) private var dismiss

    /// The page has no navigation bar; see `AuditControlRow`.
    static var hidesNavigationBar: Bool { true }

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                AuditControlRow(sectionValue: value, back: { dismiss() }, next: { advance(proxy) })
                // A thin row above the scroll view keeps the scroll view's frame below the controls.
                Color.clear.frame(height: AuditPartPlan.rowAboveViewport).accessibilityHidden(true)
                ScrollView {
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[12]) {
                        sections
                        // Room to bring the last section to the top of the visible area, and to keep it there while the
                        // audit lays the page out at other text sizes (see above).
                        trailingRoom
                    }
                    .padding(UsoolSpace.scale[10])
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .coordinateSpace(.named(auditContentSpace))
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                }
                .scrollEdgeEffectHidden(true, for: .top)
                .scrollDisabled(true)
                .accessibilityIdentifier(pageIdentifier)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
            }
            .toolbar(.hidden, for: .navigationBar)
            // The page opens at its very top, with the first section lower than the Next section button puts
            // it. Put it there, then read the tree and plan the parts, before the first audit.
            .task {
                // A page that leaves the screen before it is planned stops here instead of reading a tree it left.
                guard (try? await Task.sleep(for: .milliseconds(300))) != nil else { return }
                withAnimation(nil) { proxy.scrollTo(0, anchor: .top) }
                guard (try? await Task.sleep(for: .milliseconds(500))) != nil else { return }
                await readPaint()
                // As tall as all the content above it, so the offset of any section stays within the content
                // however short the content gets.
                fixedTrailingRoom = contentHeight
                makePlans()
                isPlanned = true
            }
        }
    }

    @ViewBuilder private var trailingRoom: some View {
        if let fixedTrailingRoom {
            Color.clear.frame(height: fixedTrailingRoom).accessibilityHidden(true)
        } else {
            Color.clear.containerRelativeFrame(.vertical).accessibilityHidden(true)
        }
    }

    /// Every catalog section is a direct child of the page, so each gets an anchor the Next section button scrolls
    /// to.
    private var sections: some View {
        Group(subviews: content) { subviews in
            ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                subview
                    // Breathing room above the section: an element flush with the top edge of the visible area
                    // is measured against the bar's edge pixels as well, and fails contrast on them.
                    .padding(.top, Self.roomAbove)
                    // A section shown in parts gets blank room below its last element, so a part can start in a gap
                    // above the last elements and still have the section fill the visible area.
                    .padding(.bottom, bottomRoom(of: index))
                    // The audit test reads this container's frame to prove the section is on screen before it
                    // audits it. Numbered from 1, as the Next section button counts.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("catalogSection.\(index + 1)")
                    // Only the section on screen is in the tree: the audit scrolls to an off-screen element itself and
                    // would judge sections that are not the one shown. Until the plans are made every section is
                    // exposed, so the page can read where its elements are.
                    .accessibilityHidden(isPlanned && Self.isHiddenFromAccessibility(index: index, current: section))
                    .id(index)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heights[index] = $0 }
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(auditContentSpace)).minY } action: {
                        sectionTops[index] = $0
                    }

                    .onAppear { sectionCount = subviews.count }
                if index < subviews.count - 1 {
                    Color.clear
                        .containerRelativeFrame(.vertical)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    /// Reads the painted bands of every section taller than the visible area, then puts the page back at its top.
    private func readPaint() async {
        guard viewportHeight > 0, let scroll = AuditPaintScan.scrollView(contentHeight: contentHeight) else { return }
        var read: [Int: [AuditPartPlan.Span]] = [:]
        for (index, height) in heights where height > viewportHeight {
            guard let top = sectionTops[index] else { continue }
            read[index] = await AuditPaintScan.bands(in: scroll, top: top, height: height)
        }
        scroll.setContentOffset(.zero, animated: false)
        try? await Task.sleep(for: .milliseconds(200))
        bands = read
    }

    static func isHiddenFromAccessibility(index: Int, current: Int) -> Bool { index != current }

    /// The breathing room above each section, inside the section's element.
    private static var roomAbove: CGFloat { UsoolSpace.scale[11] }

    /// The blank room added below a section shown in parts: half the viewport.
    private var roomBelowTallSection: CGFloat { viewportHeight * 0.5 }

    private func bottomRoom(of index: Int) -> CGFloat { partCount(of: index) > 1 ? roomBelowTallSection : 0 }

    /// The parts a section is shown in: one when it fits the viewport, else as many as its plan has.
    private func partCount(of index: Int) -> Int { plans[index]?.count ?? 1 }

    /// Where in the viewport a part of a section sits. Scrolling to the point at fraction f of a section with the
    /// anchor at the same fraction f of the viewport puts the section's point (H - V) * f at the top of the
    /// viewport, for a section of height H in a viewport of height V. So the part that starts at `top` needs
    /// f = top / (H - V). A section that fits has one part, at f = 0.
    private func anchor(part: Int, of index: Int) -> UnitPoint {
        guard let top = plans[index]?[part], let height = heights[index], height > viewportHeight else {
            return UnitPoint(x: 0, y: 0)
        }
        let offset = AuditPartPlan.offset(forTop: top, height: height, viewport: viewportHeight)
        return UnitPoint(x: 0, y: min(1, max(0, offset / (height - viewportHeight))))
    }

    private var value: String {
        guard isPlanned else { return "Preparing" }
        let base = "Section \(section + 1) of \(sectionCount)"
        let parts = partCount(of: section)
        return parts > 1 ? "\(base), part \(part + 1) of \(parts)" : base
    }

    /// Reads the page's accessibility tree, with every section exposed, and plans each section's parts around the
    /// gaps between its elements. A section whose elements cannot be read gets evenly spaced parts.
    private func makePlans() {
        let reading = AuditTreeReader.read()
        var made: [Int: [CGFloat]] = [:]
        for (index, height) in heights where height > viewportHeight && viewportHeight > 0 {
            let container = reading.containers[index + 1]
            // The container's frame is the section without the room above it.
            let top = (container?.minY ?? 0) - Self.roomAbove
            var elements = container == nil ? [] : reading.leaves[index + 1, default: []].map {
                AuditPartPlan.Span(top: $0.minY - top, bottom: $0.maxY - top)
            }
            // What is painted is not all in the tree (a divider), and what is in the tree is more than what is painted
            // (the leading between the lines of one text): a gap is outside both.
            elements += bands[index] ?? []
            // Nothing read: the section counts as one element, so its parts are evenly spaced.
            if elements.isEmpty { elements = [AuditPartPlan.Span(top: 0, bottom: height)] }
            made[index] = AuditPartPlan.tops(
                elements: elements, height: height + roomBelowTallSection, viewport: viewportHeight
            )
        }
        plans = made
    }

    private func advance(_ proxy: ScrollViewProxy) {
        guard isPlanned, sectionCount > 0 else { return }
        if part + 1 < partCount(of: section) {
            part += 1
        } else if section + 1 < sectionCount {
            section += 1
            part = 0
        }
        withAnimation(nil) {
            proxy.scrollTo(section, anchor: anchor(part: part, of: section))
        }
    }
}

/// The page's Back and Next section buttons, in a row above the sections: plain buttons built from `IconButton`
/// (44 pt, labelled), with the identifiers the audit test queries. The Next section button's value says where the
/// page is. The row's own identifier lets a test take the visible area from its bottom edge.
struct AuditControlRow: View {
    static let backIdentifier = "catalogBack"
    static let nextIdentifier = "catalogNextSection"
    static let rowIdentifier = "catalogControls"

    let sectionValue: String
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        HStack {
            IconButton(systemName: "chevron.left", accessibilityLabel: "Back", action: back)
                .accessibilityIdentifier(Self.backIdentifier)
            Spacer(minLength: 0)
            IconButton(systemName: "arrow.down.to.line", accessibilityLabel: "Next section", action: next)
                .accessibilityValue(Text(verbatim: sectionValue))
                .accessibilityIdentifier(Self.nextIdentifier)
        }
        .padding(.horizontal, UsoolSpace.scale[10])
        .padding(.vertical, UsoolSpace.scale[4])
        .background(UsoolColor.Surface.canvas)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.rowIdentifier)
    }
}

/// Where the parts of a section taller than the viewport start. Pure, so `AuditSectionsPageTests` can check it.
enum AuditPartPlan {
    /// An element's extent in the section's own coordinates.
    struct Span: Equatable {
        let top: CGFloat
        let bottom: CGFloat
    }

    /// The most a part may advance past the one before: the rest overlaps, so an element is whole in at least one
    /// part when it is shorter than the overlap.
    static let longestAdvance: CGFloat = 0.9
    /// The least a part is worth advancing; a gap closer than this is passed over.
    static let shortestAdvance: CGFloat = 0.3
    /// The advance when no gap is to be had (an element taller than the area).
    static let fallbackAdvance: CGFloat = 0.6
    /// The most room left above the element a part starts at, so it is not flush with the top edge.
    static let breathing: CGFloat = UsoolSpace.scale[11]

    /// The height of the thin row above the scroll view that keeps its frame below the navigation bar. The scroll
    /// view's top, where an offset puts the section's point, is this far below the top of the visible area.
    static let rowAboveViewport: CGFloat = 1

    /// The scroll offset that puts the point `top` of a section (as planned by `tops`) on the top edge of the
    /// visible area, not of the scroll view: the part's boundary lies on the edge, so the element above it is wholly
    /// above the area. Without the row's height the element above it kept its last point inside the area and the
    /// audit failed contrast on it with no element named (StageAccordion, G2-78). The first part is not moved, and no
    /// offset goes past the section's end.
    static func offset(forTop top: CGFloat, height: CGFloat, viewport: CGFloat) -> CGFloat {
        guard top > 0 else { return 0 }
        return min(top + rowAboveViewport, max(0, height - viewport))
    }

    /// The top of each part, in the section's coordinates, for a section of `height` shown in a viewport of
    /// `viewport`, where `height` includes the blank room the page adds below a section shown in parts. The first
    /// is 0. Every other lies in a gap between elements, as late as the advance allows, so no
    /// element is cut by the top edge; where there is no such gap (an element taller than the viewport) it advances by
    /// a fixed stride instead. The last part ends at or past the last element, and no part starts below `height -
    /// viewport`, so each fills the viewport with the section.
    static func tops(elements: [Span], height: CGFloat, viewport: CGFloat) -> [CGFloat] {
        guard height > viewport, viewport > 0 else { return [0] }
        let maxTop = height - viewport
        let end = elements.map(\.bottom).max() ?? height
        let starts = elements.map(\.top).sorted()
        var tops: [CGFloat] = [0]
        while let current = tops.last, current + viewport < end - 0.5, current < maxTop - 0.5 {
            let limit = min(current + viewport * longestAdvance, maxTop)
            let candidate = starts.reversed().lazy
                .compactMap { gapStart(above: $0, in: elements) }
                .first { $0 <= limit && $0 >= current + viewport * shortestAdvance }
            tops.append(candidate ?? min(current + viewport * fallbackAdvance, maxTop))
        }
        return tops
    }

    /// Where a part may start to begin at the element that starts at `top`: in the gap above it, `breathing` above
    /// it or halfway up the gap when that is less. `nil` when another element is across `top`.
    private static func gapStart(above top: CGFloat, in elements: [Span]) -> CGFloat? {
        if elements.contains(where: { $0.top < top - 0.5 && $0.bottom > top + 0.5 }) { return nil }
        let previousBottom = elements.map(\.bottom).filter { $0 <= top + 0.5 }.max() ?? 0
        let gap = max(0, top - previousBottom)
        let start = top - min(breathing, gap / 2)
        return elements.contains(where: { $0.top < start - 0.5 && $0.bottom > start + 0.5 }) ? nil : start
    }
}

/// What the page's accessibility tree holds, read from inside the app: the frame of each `catalogSection.N`
/// container and of the elements below it, on screen. XCUITest turns the tree on in the app it drives; without it
/// the reading is empty and every section is planned with the fixed stride.
@MainActor
enum AuditTreeReader {
    struct Reading {
        var containers: [Int: CGRect] = [:]
        var leaves: [Int: [CGRect]] = [:]
    }

    /// SwiftUI builds its accessibility tree only while the automation flag is on. The flag is a private symbol of
    /// `libAccessibility`, looked up at run time; this file is DEBUG only. It is put back as it was found.
    static func read() -> Reading {
        typealias Setter = @convention(c) (Int32) -> Void
        typealias Getter = @convention(c) () -> UInt8
        let handle = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW)
        let setter = handle.flatMap { dlsym($0, "_AXSSetAutomationEnabled") }.map { unsafeBitCast($0, to: Setter.self) }
        let getter = handle.flatMap { dlsym($0, "_AXSAutomationEnabled") }.map { unsafeBitCast($0, to: Getter.self) }
        let before: Int32 = (getter?() ?? 0) != 0 ? 1 : 0
        setter?(1)
        defer { setter?(before) }
        return readTree()
    }

    private static func readTree() -> Reading {
        var reading = Reading()
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        for window in windows { visit(window, section: nil, into: &reading, depth: 0) }
        return reading
    }

    private static func identifier(of object: NSObject) -> String? {
        guard object.responds(to: Selector(("accessibilityIdentifier"))) else { return nil }
        return object.value(forKey: "accessibilityIdentifier") as? String
    }

    private static func frame(of object: NSObject) -> CGRect {
        let frame = object.accessibilityFrame
        return frame.isEmpty ? (object.accessibilityPath?.bounds ?? .zero) : frame
    }

    private static func visit(_ object: NSObject, section: Int?, into reading: inout Reading, depth: Int) {
        guard depth < 60 else { return }
        var section = section
        if let identifier = identifier(of: object),
            identifier.hasPrefix("catalogSection."), let number = Int(identifier.dropFirst("catalogSection.".count)) {
            section = number
            reading.containers[number] = frame(of: object)
        }
        if object.isAccessibilityElement {
            if let section { reading.leaves[section, default: []].append(frame(of: object)) }
            return
        }
        for child in children(of: object) { visit(child, section: section, into: &reading, depth: depth + 1) }
    }

    /// What a node holds: the elements it lists, else its indexed elements, else its subviews.
    private static func children(of object: NSObject) -> [NSObject] {
        if let children = object.accessibilityElements { return children.compactMap { $0 as? NSObject } }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }
        }
        return (object as? UIView)?.subviews ?? []
    }
}
#endif
