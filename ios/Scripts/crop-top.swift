// Keeps the top rows of a PNG: the first screenful of a whole prototype frame, for the G3 side-by-sides.
// usage: swift ios/Scripts/crop-top.swift IN.png OUT.png HEIGHT_IN_PIXELS
import AppKit

let args = CommandLine.arguments
guard args.count == 4, let rows = Int(args[3]), let image = NSImage(contentsOfFile: args[1]),
      let whole = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
      let top = whole.cropping(to: CGRect(x: 0, y: 0, width: whole.width, height: min(rows, whole.height))),
      let png = NSBitmapImageRep(cgImage: top).representation(using: .png, properties: [:])
else {
    FileHandle.standardError.write(Data("usage: crop-top.swift IN.png OUT.png HEIGHT_IN_PIXELS\n".utf8))
    exit(1)
}
try png.write(to: URL(fileURLWithPath: args[2]))
