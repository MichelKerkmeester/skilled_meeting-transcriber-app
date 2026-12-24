// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Model Picker Header
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. HEADER
/// The pinned line above the model picker results: the model a surface uses now stays visible
/// whichever page or filter the results show, so a filtered list never hides the current choice.
struct TranscriberModelPickerHeader: View {
    let label: String
    let name: String

    var body: some View {
        HStack(spacing: TranscriberTheme.spacing8) {
            Text(label)
                .font(TranscriberTheme.metadata())
                .foregroundStyle(TranscriberTheme.textTertiary)
            Text(name)
                .font(TranscriberTheme.captionMedium())
                .foregroundStyle(TranscriberTheme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, TranscriberTheme.spacing16)
        .frame(height: TranscriberTheme.controlHeight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label + ", " + name)
    }
}
