// ───────────────────────────────────────────────────────────────
// MODULE: Recording Indicator Style Picker
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Three full-width radio rows under one shared header row. The approved board aligns every
// style's At rest and Recording previews in columns so Classic and Minimal can be compared
// directly, including where they match while recording.
import SwiftUI

struct RecordingIndicatorStylePicker: View {
    let selection: RecordingIndicatorStyle
    var accent: Color = MuesliTheme.accent
    let onSelect: (RecordingIndicatorStyle) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: MuesliTheme.spacing12) {
            Text(RecordingIndicatorStyleLogic.title)
                .font(MuesliTheme.title3())
                .foregroundStyle(MuesliTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            headerRow
            VStack(spacing: MuesliTheme.spacing12) {
                ForEach(RecordingIndicatorStyleLogic.rows, id: \.style) { row in
                    RecordingIndicatorStyleRow(row: row, selection: selection, accent: accent, onSelect: onSelect)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.muesliZoomExempt, true)
    }

    /// The one shared header row: Style, At rest and Recording. The state labels appear here
    /// and never inside every preview.
    private var headerRow: some View {
        HStack(spacing: MuesliTheme.spacing16) {
            Text(RecordingIndicatorStyleLogic.headers[0])
                .frame(width: RecordingIndicatorStyleLogic.labelColumnWidth, alignment: .leading)
            HStack(spacing: RecordingIndicatorStyleLogic.previewSpacing) {
                Text(RecordingIndicatorStyleLogic.headers[1])
                    .frame(width: RecordingIndicatorStyleLogic.previewFieldSize.width)
                Text(RecordingIndicatorStyleLogic.headers[2])
                    .frame(width: RecordingIndicatorStyleLogic.previewFieldSize.width)
            }
            Spacer(minLength: 0)
        }
        .font(MuesliTheme.caption())
        .foregroundStyle(MuesliTheme.textSecondary)
        .accessibilityHidden(true)
    }
}
