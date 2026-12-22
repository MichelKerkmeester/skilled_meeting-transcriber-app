// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Divider
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// The one hairline rule between sections and rows. A horizontal rule fills its container at one
/// point; a vertical rule fills its height at one point. The colour is a semantic border role,
/// never a raw colour, so a divider follows the theme's warm ladder.
struct TranscriberDivider: View {
    enum Orientation {
        case horizontal, vertical
    }

    enum Tone {
        /// A rule inside a raised surface or between cards.
        case surface
        /// The hairline under a list search bar or between list columns.
        case list

        var color: Color {
            switch self {
            case .surface: return TranscriberTheme.surfaceBorder
            case .list: return TranscriberTheme.listHairline
            }
        }
    }

    var orientation: Orientation = .horizontal
    var tone: Tone = .surface

    var body: some View {
        Rectangle()
            .fill(tone.color)
            .frame(width: orientation == .vertical ? TranscriberTheme.hairline : nil,
                   height: orientation == .horizontal ? TranscriberTheme.hairline : nil)
            .accessibilityHidden(true)
    }
}
