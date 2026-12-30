import XCTest

/// The text sizes G2-22 audits at. Dynamic Type goes in through the launch argument the system reads for an app;
/// Reduce Motion is on for all three.
enum CatalogAuditTextSize: String, CaseIterable {
    case standard, accessibility3, accessibility5

    /// The category name the system reads, which must be the size this case is named for.
    var contentSizeCategory: String? {
        switch self {
        case .standard: return nil
        case .accessibility3: return "UICTContentSizeCategoryAccessibilityXL"
        case .accessibility5: return "UICTContentSizeCategoryAccessibilityXXXL"
        }
    }

    var launchArguments: [String] {
        let reduceMotion = ["-UIAccessibilityReduceMotionEnabled", "YES"]
        guard let category = contentSizeCategory else { return reduceMotion }
        return ["-UIPreferredContentSizeCategoryName", category] + reduceMotion
    }
}
