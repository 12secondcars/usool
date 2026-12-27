#if DEBUG
import SwiftUI
import UsoolDesign

/// The catalog page as `CatalogAuditTests` audits it. `performAccessibilityAudit` scrolls a scroll view itself when
/// it wants an element that is partly hidden, then samples the screenshot at the old position, and it measures an
/// element under the navigation bar against the bar's pixels. That made the contrast and clipping findings differ
/// from run to run (frames before and after the audit differed by 10 to 236 pt). So here:
/// - the page cannot be scrolled by a gesture or by the audit; only the toolbar's Next section button moves it,
///   with a jump (no animation, no inertia);
/// - the scroll view's frame starts below the navigation bar, so the top of the visible area is the bar's edge;
/// - one blank screen separates the sections, so a section scrolled to the top stands alone, with nothing half
///   under the bar or half off the bottom edge;
/// - a section taller than the visible area (a long verse at AX3 and AX5) is shown in parts, each a jump, the
///   first with the section's top at the top of the area and the last with its bottom at the bottom, so the audit
///   sees all of it;
/// - every section is laid out the whole time (nothing is lazy), but only the section on screen is in the
///   accessibility tree: a programmatic scroll ignores `scrollDisabled`, so the audit scrolled to an off-screen
///   element itself and judged sections that were not the one shown. The blank spacers are hidden too.
///
/// The button's value is "Section s of S" for a section that fits, and "Section s of S, part p of P" for one that
/// does not. The test presses the button until the value reads the last part of the last section.
struct AuditSectionsPage<Content: View>: View {
    @ViewBuilder let content: Content
    @State private var section = 0
    @State private var part = 0
    @State private var sectionCount = 0
    @State private var heights: [Int: CGFloat] = [:]
    @State private var viewportHeight: CGFloat = 0

    /// How much of the viewport each later part advances by; the rest overlaps, so an element is whole in at
    /// least one part when it is shorter than the overlap.
    private let strideFraction: CGFloat = 0.6

    var body: some View {
        VStack(spacing: 0) {
            // A thin row above the scroll view keeps the scroll view's frame below the navigation bar.
            Color.clear.frame(height: 1).accessibilityHidden(true)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: UsoolSpace.scale[12]) {
                        sections
                        // Room to bring the last section to the top of the visible area.
                        Color.clear
                            .containerRelativeFrame(.vertical)
                            .accessibilityHidden(true)
                    }
                    .padding(UsoolSpace.scale[10])
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollEdgeEffectHidden(true, for: .top)
                .scrollDisabled(true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { viewportHeight = $0 }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) { nextSectionButton(proxy) }
                }
                // The page opens at its very top, with the first section lower than the Next section button puts
                // it. Put it there before the first audit.
                .task {
                    try? await Task.sleep(for: .milliseconds(300))
                    withAnimation(nil) { proxy.scrollTo(0, anchor: .top) }
                }
            }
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
                    .padding(.top, UsoolSpace.scale[11])
                    // The audit test reads this container's frame to prove the section is on screen before it
                    // audits it. Numbered from 1, as the Next section button counts.
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("catalogSection.\(index + 1)")
                    // Only the section on screen is in the tree: the audit scrolls to an off-screen element itself and
                    // would judge sections that are not the one shown.
                    .accessibilityHidden(Self.isHiddenFromAccessibility(index: index, current: section))
                    .id(index)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heights[index] = $0 }
                    .onAppear { sectionCount = subviews.count }
                if index < subviews.count - 1 {
                    Color.clear
                        .containerRelativeFrame(.vertical)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    static func isHiddenFromAccessibility(index: Int, current: Int) -> Bool { index != current }

    /// The parts a section is shown in: one when it fits the viewport, else enough to cover it.
    private func partCount(of index: Int) -> Int {
        guard let height = heights[index], viewportHeight > 0, height > viewportHeight else { return 1 }
        return 1 + Int(((height - viewportHeight) / (viewportHeight * strideFraction)).rounded(.up))
    }

    /// Where in the viewport a part of a section sits. Scrolling to the point at fraction f of a section with the
    /// anchor at the same fraction f of the viewport shows the section's top for f = 0, its bottom for f = 1 and
    /// the stretch between for the parts between. A section that fits has one part, at f = 0.
    private func anchor(part: Int, of parts: Int) -> UnitPoint {
        UnitPoint(x: 0, y: parts > 1 ? CGFloat(part) / CGFloat(parts - 1) : 0)
    }

    private var value: String {
        let base = "Section \(section + 1) of \(sectionCount)"
        let parts = partCount(of: section)
        return parts > 1 ? "\(base), part \(part + 1) of \(parts)" : base
    }

    private func nextSectionButton(_ proxy: ScrollViewProxy) -> some View {
        Button {
            guard sectionCount > 0 else { return }
            if part + 1 < partCount(of: section) {
                part += 1
            } else if section + 1 < sectionCount {
                section += 1
                part = 0
            }
            withAnimation(nil) {
                proxy.scrollTo(section, anchor: anchor(part: part, of: partCount(of: section)))
            }
        } label: {
            Image(systemName: "arrow.down.to.line")
        }
        .accessibilityLabel(Text(verbatim: "Next section"))
        .accessibilityValue(Text(verbatim: value))
        .accessibilityIdentifier("catalogNextSection")
    }
}
#endif
