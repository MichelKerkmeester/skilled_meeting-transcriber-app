// Measures Inter stem widths, SF Symbol stroke widths and glyph bounding boxes against Phosphor at UI sizes.
import AppKit
import CoreText
let args = CommandLine.arguments
let fontDir = args[1], svgDir = args[2]
func stem(_ face: String) -> CGFloat {
    let url = URL(fileURLWithPath: "\(fontDir)/Inter-\(face).ttf")
    let desc = (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as! [CTFontDescriptor])[0]
    let f = CTFontCreateWithFontDescriptor(desc, 1000, nil)
    var ch: [UniChar] = Array("l".utf16); var g = [CGGlyph](repeating: 0, count: 1)
    CTFontGetGlyphsForCharacters(f, &ch, &g, 1)
    return CTFontCreatePathForGlyph(f, g[0], nil)!.boundingBox.width / 1000
}
for face in ["Regular", "Medium", "SemiBold", "Bold"] { print(String(format: "Inter %@ stem: %.4f em (%.2f pt at 14, %.2f pt at 13)", face, stem(face), stem(face) * 14, stem(face) * 13)) }
let scale: CGFloat = 8
func alphaBox(_ draw: (NSRect) -> Void, side: CGFloat) -> (CGRect, Int) {
    let px = Int(side * scale)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(NSRect(x: 0, y: 0, width: px, height: px)); NSGraphicsContext.restoreGraphicsState()
    var minX = px, minY = px, maxX = -1, maxY = -1
    for y in 0..<px { for x in 0..<px { if rep.colorAt(x: x, y: y)!.alphaComponent > 0.5 { minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y) } } }
    // Count the filled run down the vertical centre line, which is the stroke thickness for a horizontal bar.
    var run = 0; let cx = px / 2
    for y in 0..<px where rep.colorAt(x: cx, y: y)!.alphaComponent > 0.5 { run += 1 }
    return (CGRect(x: CGFloat(minX) / scale, y: CGFloat(minY) / scale, width: CGFloat(maxX - minX + 1) / scale, height: CGFloat(maxY - minY + 1) / scale), run)
}
func sf(_ name: String, _ pt: CGFloat, _ w: NSFont.Weight) -> (CGRect, Int) {
    // Configure the symbol at the raster scale so it draws as vectors, never as an upscaled bitmap.
    let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)!.withSymbolConfiguration(.init(pointSize: pt * scale, weight: w))!
    return alphaBox({ r in
        let s = img.size; let o = NSRect(x: (r.width - s.width) / 2, y: (r.height - s.height) / 2, width: s.width, height: s.height)
        img.draw(in: o) }, side: pt * 2)
}
func ph(_ name: String, _ weight: String, _ pt: CGFloat) -> (CGRect, Int) {
    let file = weight == "regular" ? "\(svgDir)/regular/\(name).svg" : "\(svgDir)/\(weight)/\(name)-\(weight).svg"
    let img = NSImage(contentsOf: URL(fileURLWithPath: file))!
    return alphaBox({ r in img.draw(in: NSRect(x: r.width / 4, y: r.height / 4, width: pt * scale, height: pt * scale)) }, side: pt * 2)
}
for pt in [12, 14, 16, 20] as [CGFloat] {
    let (_, sfReg) = sf("minus", pt, .regular), (_, sfMed) = sf("minus", pt, .medium)
    let (_, phReg) = ph("minus", "regular", pt), (_, phBold) = ph("minus", "bold", pt)
    print(String(format: "%2.0f pt stroke: SF regular %.2f, SF medium %.2f, Phosphor regular %.2f, Phosphor bold %.2f", pt, CGFloat(sfReg) / scale, CGFloat(sfMed) / scale, CGFloat(phReg) / scale, CGFloat(phBold) / scale))
}
let pairs = [("magnifyingglass", "magnifying-glass"), ("folder", "folder"), ("trash", "trash"), ("gearshape", "gear-six"), ("mic", "microphone"), ("calendar", "calendar-blank"), ("person.2", "users"), ("doc.on.doc", "copy")]
for pt in [12, 16] as [CGFloat] { for (s, p) in pairs {
    let (a, _) = sf(s, pt, .regular), (b, _) = ph(p, "regular", pt)
    print(String(format: "%2.0f pt %@ SF %.1fx%.1f vs Phosphor %@ %.1fx%.1f", pt, s, a.width, a.height, p, b.width, b.height))
} }
