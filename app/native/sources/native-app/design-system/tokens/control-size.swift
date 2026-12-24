// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Control Size
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one size name of every control: buttons, icon buttons, segmented controls, menu labels,
/// pop-ups and fields. Controls of one size stand on one line at one height. The lengths are in
/// plain points and go through `rem(_:)`; the font follows the zoom by itself. The switch keeps
/// the system's `controlSize`, and a key cap is not a control.
enum TranscriberControlSize: CaseIterable, Equatable, Hashable, Sendable {
    case compact, regular, large

    var height: CGFloat {
        switch self {
        case .compact: return 22
        case .regular: return 28
        case .large: return 36
        }
    }

    var glyph: CGFloat {
        switch self {
        case .compact: return 14
        case .regular: return 16
        case .large: return 20
        }
    }

    /// The room between a text label and the edge of its control.
    var sidePadding: CGFloat {
        switch self {
        case .compact: return 8
        case .regular: return 10
        case .large: return 12
        }
    }

    /// The label's type role on one scale. A zoom exempt view passes `.fixed`.
    func font(_ metrics: TranscriberMetrics = .live) -> Font {
        self == .large ? metrics.calloutMedium() : metrics.captionMedium()
    }

    // The names the separate size enums had. Files that are held back still use them.
    var minHeight: CGFloat { height }
    var side: CGFloat { height }
}
