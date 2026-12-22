// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Avatar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A person's initials in an Iron circle: 22 points with 9 point type in a row, larger in a
/// detail header.
struct TranscriberAvatar: View {
    let name: String
    var size: CGFloat = 22
    var fontSize: CGFloat = 9

    /// The first letters of up to two words, or a question mark when the name has no letters.
    static func initials(_ name: String) -> String {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }

    var body: some View {
        Text(Self.initials(name))
            .font(TranscriberTheme.font(size: fontSize))
            .foregroundStyle(TranscriberTheme.textPrimary)
            .frame(width: rem(size), height: rem(size))
            .background(TranscriberTheme.listIron, in: Circle())
            .accessibilityHidden(true)
    }
}

