// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Avatar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A person's initials in an Iron circle: 22 points with 9 point type in a row, larger in a
/// detail header. Both sizes are plain points, the view scales them itself and keeps actual size
/// on a floating surface.
struct TranscriberAvatar: View {
    let name: String
    var size = TranscriberAvatarSize.row.side
    var fontSize = TranscriberAvatarSize.row.initialsSize
    @Environment(\.transcriberZoomExempt) private var exempt
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    /// The first letters of up to two words, uppercased, or a question mark when the name has no
    /// letters. One case serves every surface that draws the shared face.
    static func initials(_ name: String) -> String {
        let letters = name.split(whereSeparator: \.isWhitespace).prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    var body: some View {
        Text(Self.initials(name))
            .textCase(.uppercase)
            .font(m.font(size: fontSize))
            // Wide letters shrink to fit the circle instead of losing the second one to an ellipsis.
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(TranscriberTheme.textPrimary)
            .frame(width: m.rem(size), height: m.rem(size))
            .background(TranscriberTheme.listIron, in: Circle())
            .accessibilityHidden(true)
    }
}

