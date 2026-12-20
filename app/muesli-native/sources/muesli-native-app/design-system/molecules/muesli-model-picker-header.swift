// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Model Picker Header
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. HEADER
/// The pinned line above the model picker results: the model a surface uses now stays visible
/// whichever page or filter the results show, so a filtered list never hides the current choice.
struct MuesliModelPickerHeader: View {
    let label: String
    let name: String

    var body: some View {
        HStack(spacing: MuesliTheme.spacing8) {
            Text(label)
                .font(MuesliTheme.metadata())
                .foregroundStyle(MuesliTheme.textTertiary)
            Text(name)
                .font(MuesliTheme.captionMedium())
                .foregroundStyle(MuesliTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, MuesliTheme.spacing16)
        .frame(height: rem(28))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label + ", " + name)
    }
}
