import SwiftUI

public enum UsoolColor {
  public enum Brand {
    public static let green = Color(hex: 0x009000), white = Color(hex: 0xFFFFFF), black = Color(hex: 0x000000)
    public static let blue  = Color(hex: 0x1A5F8D), gold  = Color(hex: 0xAF934C)
  }
  public enum Green { public static let s700 = Color(hex: 0x007A00), s800 = Color(hex: 0x005C00), s900 = Color(hex: 0x003D00) }
  public enum Gold  { public static let s700 = Color(hex: 0x7A6635), s900 = Color(hex: 0x3B3220) }
  public enum Surface {
    public static let canvas = Color(hex: 0xFAF8F3), card = Color(hex: 0xFFFFFF), goldTint = Color(hex: 0xF6F2E8)
    public static let greenTint = Color(hex: 0xE6F4E6), blueTint = Color(hex: 0xE6EEF4), muted = Color(hex: 0xF0EEE8)
  }
  public static let track = Color(hex: 0xECEAE3)
  public enum Border { public static let `default` = Color(hex: 0xE1DFD7), subtle = Color(hex: 0xE7E5DE), radioOff = Color(hex: 0xB9BDB8) }
  public enum Text {
    public static let primary = Color(hex: 0x000000), body = Color(hex: 0x222222), secondary = Color(hex: 0x4A4A4A)
    public static let muted = Color(hex: 0x5E5E5E), onDark = Color(hex: 0xFFFFFF), onDarkMuted = Color(hex: 0xD4D4D4)
  }
  public enum Ring { public static let todo = Color(hex: 0x4DA64D), focus = Color(hex: 0x1A5F8D) }
  public enum Feedback { public static let wrongBorder = Color(hex: 0xC2410C), wrongFill = Color(hex: 0xFDF0E9) }
  public struct SchoolColors: Sendable { public let solid: Color; public let fill: Color }
  public enum School {
    public static let hanafi  = SchoolColors(solid: Color(hex: 0x1A5F8D), fill: Color(hex: 0xE6EEF4))
    public static let maliki  = SchoolColors(solid: Color(hex: 0x007A00), fill: Color(hex: 0xE6F4E6))
    public static let shafii  = SchoolColors(solid: Color(hex: 0x7A6635), fill: Color(hex: 0xF6F2E8))
    public static let hanbali = SchoolColors(solid: Color(hex: 0x000000), fill: Color(hex: 0xF0EEE8))
    public static let unsure  = SchoolColors(solid: Color(hex: 0x3A3A3A), fill: Color(hex: 0xF0EEE8))
  }
}

public enum UsoolRadius { public static let xs: CGFloat = 3, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 20, xxl: CGFloat = 22 }
public enum UsoolSpace { public static let scale: [CGFloat] = [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 24, 28, 32, 40, 52, 64] }
public enum UsoolFontName { public static let sans = "PlusJakartaSans", arabic = "Amiri" }   // PostScript family names; weights resolved per file
public enum UsoolMotion { public static let fast = 0.12, base = 0.15, dial = 0.22; public static let pressOpacity = 0.82 }
