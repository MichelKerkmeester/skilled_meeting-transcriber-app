// ───────────────────────────────────────────────────────────────
// MODULE: AI Icon Image
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI
#if canImport(AppKit)
import AppKit

/// Template `NSImage` copies of Phosphor glyphs for AppKit-drawn surfaces such as menu items,
/// `NSButton` images and the notch. One cached image per glyph, weight, badge and size.
public enum AIIconImage {
    private static let cache = NSCache<NSString, NSImage>()

    /// A template image of `name` at `size` points, with an optional badge at the lower
    /// trailing corner. The image is cached and redrawn as a vector at every backing scale.
    public static func image(_ name: AIIconName, weight: AIIconWeight = .bold, size: CGFloat = 16,
                             badge: AIIconBadge? = nil) -> NSImage {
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
    public static func paths(_ name: AIIconName, weight: AIIconWeight, size: CGFloat,
                             badge: AIIconBadge?) -> [CGPath] {
        var result: [CGPath] = []
        if let badge {
            let main = size * 0.84
            result.append(AIIconShape(name: name, weight: weight)
                .path(in: CGRect(x: 0, y: 0, width: main, height: main)).cgPath)
            let small = size * 0.54
            result.append(AIIconShape(name: badge.name, weight: .bold)
                .path(in: CGRect(x: size - small, y: size - small, width: small, height: small)).cgPath)
        } else {
            result.append(AIIconShape(name: name, weight: weight)
                .path(in: CGRect(x: 0, y: 0, width: size, height: size)).cgPath)
        }
        return result
    }

    private static func render(name: AIIconName, weight: AIIconWeight, size: CGFloat,
                               badge: AIIconBadge?) -> NSImage {
        let glyphs = paths(name, weight: weight, size: size, badge: badge)
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            // SwiftUI paths are built with the origin at the top left, AppKit draws with the
            // origin at the bottom left, so flip the context vertically around the square.
            context.translateBy(x: 0, y: size)
            context.scaleBy(x: 1, y: -1)
            context.setFillColor(NSColor.black.cgColor)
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
