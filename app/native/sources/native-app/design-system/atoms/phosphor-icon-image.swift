// ───────────────────────────────────────────────────────────────
// MODULE: Phosphor Icon Image
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
#if canImport(AppKit)
import AppKit

/// Template `NSImage` copies of Phosphor glyphs for AppKit-drawn surfaces such as menu items,
/// `NSButton` images and the notch. One cached image per glyph, weight, badge and size.
public enum TranscriberPhosphorImage {
    private static let cache = NSCache<NSString, NSImage>()

    /// A template image of `name` at `size` points, with an optional badge at the lower
    /// trailing corner. The image is cached and redrawn as a vector at every backing scale.
    public static func image(_ name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight = .bold, size: CGFloat = 16,
                             badge: TranscriberPhosphorBadge? = nil) -> NSImage {
        let key = "\(name.rawValue)|\(weight.rawValue)|\(badge?.rawValue ?? "-")|\(size)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        let image = render(name: name, weight: weight, size: size, badge: badge)
        cache.setObject(image, forKey: key)
        return image
    }

    /// Drops every cached image, for tests that change the environment.
    public static func clearCache() {
        cache.removeAllObjects()
    }

    /// The paths one glyph draws, in a square of `size` points with its origin at the top left.
    /// A badged glyph returns the main glyph with its gap cut out, then the badge.
    public static func paths(_ name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight, size: CGFloat,
                             badge: TranscriberPhosphorBadge?) -> [CGPath] {
        let frame = CGRect(x: 0, y: 0, width: size, height: size)
        guard let badge else {
            return [TranscriberPhosphorShape(name: name, weight: weight).path(in: frame).cgPath]
        }
        let parts = TranscriberPhosphorBadgeLayout.paths(name, weight: weight, badge: badge, in: frame)
        return [parts.glyph.cgPath, parts.badge.cgPath]
    }

    private static func render(name: TranscriberPhosphorName, weight: TranscriberPhosphorWeight, size: CGFloat,
                               badge: TranscriberPhosphorBadge?) -> NSImage {
        let glyphs = paths(name, weight: weight, size: size, badge: badge)
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            // SwiftUI paths are built with the origin at the top left, AppKit draws with the
            // origin at the bottom left, so flip the context vertically around the square.
            context.translateBy(x: 0, y: size)
            context.scaleBy(x: 1, y: -1)
            // The mask fill takes the palette's void black role through its CoreGraphics builder,
            // so no raw AppKit color literal sits in the renderer. The image is a template, so
            // only the alpha the fill leaves behind reaches the screen.
            context.setFillColor(CGColor.transcriberGenericHex(TranscriberPalette.voidBlackHex))
            for path in glyphs {
                context.addPath(path)
                context.fillPath()
            }
            context.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }
}
#endif
