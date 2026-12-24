// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Status Tone
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The state a badge, a notice or a status note reports. Every tone has the same strength, so an
/// amber message never looks heavier than a red one. A surface that only names something takes
/// `neutral`, because a hue there would read as a state. Destructive buttons keep their own steps.
enum TranscriberStatusTone: CaseIterable, Equatable, Sendable {
    case accent, success, info, warning, destructive, neutral

    /// The label and glyph: a text role rather than a raw hue, so it keeps its contrast on the tint.
    var ink: Color {
        switch self {
        case .accent: return TranscriberTheme.accentText
        case .success: return TranscriberTheme.successText
        case .info: return TranscriberTheme.info
        case .warning: return TranscriberTheme.warningText
        case .destructive: return TranscriberTheme.destructiveText
        case .neutral: return TranscriberTheme.textPrimary
        }
    }

    /// The surface behind the label.
    var fill: Color { hue?.opacity(TranscriberTheme.statusFill) ?? TranscriberTheme.surfacePrimary }

    /// The edge around the surface.
    var border: Color { hue?.opacity(TranscriberTheme.statusBorder) ?? TranscriberTheme.surfaceBorder }

    private var hue: Color? {
        switch self {
        case .accent: return TranscriberTheme.accent
        case .success: return TranscriberTheme.success
        case .info: return TranscriberTheme.info
        case .warning: return TranscriberTheme.transcribing
        case .destructive: return TranscriberTheme.recording
        case .neutral: return nil
        }
    }
}
