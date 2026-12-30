import SwiftUI

/// Device widths and text sizes the snapshot tests use (QA §4.4, §4.9).
/// Scale is always 3, appearance light, locale `en_CA`, time zone Toronto.
enum SnapshotDevice: String, CaseIterable {
    case iPhone17 = ""        // 402 pt, the default (no suffix in the file name)
    case iPhoneSE = "_se"     // 375 pt (iPhone SE, 3rd generation)

    var width: CGFloat { self == .iPhone17 ? 402 : 375 }
}

enum SnapshotTextSize: String, CaseIterable {
    case standard = "_default"
    /// The largest of the standard sizes, where a duʿaʾ row beside its Arabic is at its tightest (G2-61).
    case xxxLarge = "_xxxl"
    /// The second accessibility size. The catalog audit's "accessibility3" run used to launch here (G2-77) and now
    /// runs at true AX3; kept as extra contrast coverage. Measured on its own; no snapshot uses it.
    case ax2 = "_ax2"
    case ax3 = "_ax3"
    case ax5 = "_ax5"

    /// The sizes the snapshots cover. `ax2` is left out on purpose.
    static var allCases: [SnapshotTextSize] { [.standard, .xxxLarge, .ax3, .ax5] }

    var dynamicType: DynamicTypeSize {
        switch self {
        case .standard: .large
        case .xxxLarge: .xxxLarge
        case .ax2: .accessibility2
        case .ax3: .accessibility3
        case .ax5: .accessibility5
        }
    }
}

enum SnapshotSettings {
    static let scale: CGFloat = 3
    /// Share of pixels allowed to differ (QA §4.9): 0.1%.
    static let tolerance = 0.001
    /// Per-channel difference (0 to 255) below which two pixels count as equal (anti-aliasing noise).
    static let channelTolerance = 2
    static let locale = Locale(identifier: "en_CA")
    /// Fixed, so a view that shows a date renders the same day on every machine (CI runs in UTC).
    static let timeZone = TimeZone(identifier: "America/Toronto")!
    /// `make snapshots RECORD=1` passes this through `TEST_RUNNER_SNAPSHOT_RECORD`. Nothing else records.
    static var isRecording: Bool { ProcessInfo.processInfo.environment["SNAPSHOT_RECORD"] == "1" }
}
