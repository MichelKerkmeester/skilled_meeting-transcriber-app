// ───────────────────────────────────────────────────────────────
// MODULE: Pinned Scale Window
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit

/// An off-screen window that always draws at two pixels per point. A plain window takes the scale of
/// the main display, and on a display with one pixel per point a resized page and a fresh one round
/// their text to whole points on different sides. A comparison of the two then fails or passes by the
/// monitor that happens to be the main one.
final class PinnedScaleWindow: NSWindow {
    override var backingScaleFactor: CGFloat { 2 }
}
