// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Palette
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import AppKit
import SwiftUI

/// The notch is always black (it surrounds camera hardware). Its live activity takes the one
/// live color, coral, so recording and listening read the same on every indicator.
enum RecordingIndicatorPalette {
    static let accentHex = TranscriberTheme.recordingHex

    static var accent: NSColor { NSColor.transcriberHex(accentHex) }
}
