#if DEBUG
import SwiftUI
import UsoolDesign

struct SegmentedProgressCatalogPage: View {
    var body: some View {
        SegmentedProgress(count: 3, current: 0)
        SegmentedProgress(count: 3, current: 1)
        SegmentedProgress(count: 3, current: 2)
        SegmentedProgress(count: 3, current: 3)
        SegmentedProgress(count: 7, current: 4)
    }
}

struct ChipCatalogPage: View {
    @State private var school: SchoolChoice? = .maliki

    var body: some View {
        ChipGroup(
            options: ChipGroup<SchoolChoice>.Option.schools, selection: school, accessibilityLabel: "School of law",
            onSelect: { school = $0 }
        )
        ChipGroup.schools(selection: nil)
        ChipGroup(
            options: ChipGroup<SchoolChoice>.Option.schools, selection: .hanafi, accessibilityLabel: "Disabled group",
            isEnabled: false, onSelect: { _ in }
        )
        HStack {
            Chip(label: "Selected", isSelected: true, action: {})
            Chip(label: "Unselected", isSelected: false, action: {})
        }
    }
}

struct OptionCardCatalogPage: View {
    @State private var picked = 0

    private let items = [
        ("I just took my shahadah", "Start with the essentials: wudu and prayer"),
        ("I've been Muslim a few months", "Fill gaps in belief and worship"),
        ("I want to rebuild my basics", "Work through every stage in order"),
    ]

    var body: some View {
        VStack(spacing: UsoolSpace.scale[5]) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                OptionCard(label: item.0, subLabel: item.1, isSelected: index == picked, action: { picked = index })
            }
        }
        OptionCard(
            label: "Blocked option", subLabel: "It cannot be chosen", isSelected: false, isEnabled: false, action: {}
        )
        OptionCard(label: "A label with no sub-label", subLabel: nil, isSelected: false, action: {})
    }
}

struct TextAreaCatalogPage: View {
    @State private var text = ""
    @State private var filled = "To pray with my family and understand what I am saying."

    var body: some View {
        TextArea(
            label: "Why are you learning this?", accessibilityLabel: "Why are you learning this?",
            placeholder: "In your own words. This stays on your phone.",
            text: $text
        )
        TextArea(label: "Filled in", accessibilityLabel: "Filled in", placeholder: "In your own words.", text: $filled)
        TextArea(
            label: "Not editable", accessibilityLabel: "Not editable", placeholder: "In your own words.",
            text: .constant(""), isEnabled: false
        )
    }
}
#endif
