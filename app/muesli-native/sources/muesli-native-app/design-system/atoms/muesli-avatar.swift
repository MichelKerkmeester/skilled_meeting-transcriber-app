// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Avatar
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

/// A person's initials in an Iron circle: 22 points with 9 point type in a row, larger in a
/// detail header.
struct MuesliAvatar: View {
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
            .font(MuesliTheme.font(size: fontSize))
            .foregroundStyle(MuesliTheme.textPrimary)
            .frame(width: rem(size), height: rem(size))
            .background(MuesliTheme.listIron, in: Circle())
            .accessibilityHidden(true)
    }
}

