// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber Text Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. TRANSCRIBER TEXT BUTTON
/// A text-only action (Check again, Sign Out, Manage key…) with a 28pt target. The padding is
/// inside the label, so the clickable area exceeds the glyphs without changing their style.
struct TranscriberTextButton: View {
    let title: String
    /// Nil takes the medium caption, at actual size on a zoom exempt surface.
    let font: Font?
    let color: Color
    let action: () -> Void
    @Environment(\.transcriberZoomExempt) private var exempt
    @Environment(\.transcriberLooksEnabled) private var isEnabled
    private var m: TranscriberMetrics { exempt ? .fixed : .live }

    init(_ title: String, font: Font? = nil, color: Color = TranscriberTheme.textSecondary, action: @escaping () -> Void) {
        self.title = title
        self.font = font
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(font ?? m.captionMedium())
                .foregroundStyle(isEnabled ? color : TranscriberTheme.textTertiary)
                .lineLimit(1)
                .padding(.horizontal, m.spacing8)
                .frame(minHeight: m.controlHeight)
        }
        .buttonStyle(.transcriber(.quiet))
        .fixedSize()
    }
}

