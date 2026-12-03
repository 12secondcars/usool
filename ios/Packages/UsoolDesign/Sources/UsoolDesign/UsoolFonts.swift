import CoreText
import Foundation

/// Registers the bundled Plus Jakarta Sans and Amiri files at runtime (no `UIAppFonts`, so the package is self-contained).
public enum UsoolFonts {
    /// Weights the app uses (03 §3.1: 400 to 800).
    public enum SansWeight: CaseIterable, Sendable {
        case regular, medium, semibold, bold, extrabold

        var suffix: String {
            switch self {
            case .regular: ""
            case .medium: "Medium"
            case .semibold: "SemiBold"
            case .bold: "Bold"
            case .extrabold: "ExtraBold"
            }
        }
    }

    static var bundle: Bundle { .module }

    private static let fileNames = [
        "PlusJakartaSans-VariableFont_wght.ttf",
        "PlusJakartaSans-Italic-VariableFont_wght.ttf",
        "Amiri-Regular.ttf",
        "Amiri-Bold.ttf",
    ]

    /// Registered once per process; calling it again is free. A font that is already registered is not an error.
    public static func register() {
        _ = registered
    }

    private static let registered: Void = {
        for name in fileNames {
            guard let url = bundle.url(forResource: name, withExtension: nil, subdirectory: "Fonts") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()

    /// PostScript name of a named instance of the variable font (they are listed per weight in the file).
    static func sansName(_ weight: SansWeight, italic: Bool = false) -> String {
        let base = italic ? "\(UsoolFontName.sans)-Italic" : "\(UsoolFontName.sans)-Regular"
        guard weight != .regular else { return base }
        return italic ? "\(UsoolFontName.sans)-Italic_\(weight.suffix)-Italic" : "\(base)_\(weight.suffix)"
    }

    static func arabicName(bold: Bool) -> String {
        "\(UsoolFontName.arabic)-\(bold ? "Bold" : "Regular")"
    }
}
