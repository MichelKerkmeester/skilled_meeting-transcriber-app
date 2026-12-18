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

    var body: some View {
        Text(MuesliListRow.initials(name))
            .font(MuesliTheme.font(size: fontSize))
            .foregroundStyle(MuesliTheme.textPrimary)
            .frame(width: rem(size), height: rem(size))
            .background(MuesliTheme.listIron, in: Circle())
            .accessibilityHidden(true)
    }
}

