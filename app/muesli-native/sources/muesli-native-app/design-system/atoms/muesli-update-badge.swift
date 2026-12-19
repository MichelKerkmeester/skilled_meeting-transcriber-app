// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Update Badge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. UPDATE BADGE
/// The app's one update badge: a Mist capsule with a down-arrow glyph and a short word in the
/// Iron ink of an accent fill. The sidebar Settings row draws the label size while the icon and
/// whole label fit and drops to the indicator size before the row could truncate its label.
struct MuesliUpdateBadge: View {
    enum Size: Equatable {
        case label
        case indicator
    }

    let label: String
    var symbol: String = "arrow.down"
    var size: Size = .label
    let accessibilityLabel: String
    var accessibilityValue: String = ""

    private var horizontalPadding: CGFloat {
        size == .label ? MuesliTheme.spacing8 : MuesliTheme.spacing6
    }

    var body: some View {
        HStack(spacing: MuesliTheme.spacing4) {
            MuesliStoredIcon(symbol: symbol, size: MuesliTheme.glyphSmall)
            if size == .label {
                Text(label)
                    .font(MuesliTheme.metadata().weight(.bold))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(MuesliTheme.onAccent)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, MuesliTheme.spacing4)
        .background(MuesliTheme.accent)
        .clipShape(Capsule())
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(accessibilityValue)
    }
}
