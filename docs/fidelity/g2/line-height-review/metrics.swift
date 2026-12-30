import CoreText
import Foundation
let dir = CommandLine.arguments[1]
let files = ["PlusJakartaSans-VariableFont_wght.ttf", "PlusJakartaSans-Italic-VariableFont_wght.ttf", "Amiri-Regular.ttf", "Amiri-Bold.ttf"]
for f in files {
    let url = URL(fileURLWithPath: dir + "/" + f) as CFURL
    guard let descs = CTFontManagerCreateFontDescriptorsFromURL(url) as? [CTFontDescriptor], let d = descs.first else { print("fail", f); continue }
    let font = CTFontCreateWithFontDescriptor(d, 1000, nil)
    let upm = CTFontGetUnitsPerEm(font)
    let a = CTFontGetAscent(font), de = CTFontGetDescent(font), l = CTFontGetLeading(font)
    print(f, "name:", CTFontCopyPostScriptName(font), "upm", upm, String(format: "ascent %.1f descent %.1f leading %.1f  (per em: %.4f + %.4f + %.4f = %.4f)", a, de, l, a/1000, de/1000, l/1000, (a+de+l)/1000))
    // variations

    for w in [400.0, 600.0, 700.0, 800.0] where f.hasPrefix("PlusJakarta") {
        let tag = 0x77676874 // 'wght'
        let vd = CTFontDescriptorCreateCopyWithAttributes(d, [kCTFontVariationAttribute: [tag: w]] as CFDictionary)
        let vf = CTFontCreateWithFontDescriptor(vd, 1000, nil)
        print(String(format: "  wght %.0f: ascent %.1f descent %.1f leading %.1f", w, CTFontGetAscent(vf), CTFontGetDescent(vf), CTFontGetLeading(vf)))
    }
}
