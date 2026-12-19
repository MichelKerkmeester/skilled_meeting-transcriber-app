// ───────────────────────────────────────────────────────────────
// MODULE: Muesli Text Button
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import SwiftUI

// MARK: - 1. MUESLI TEXT BUTTON
/// A text-only action (Check again, Sign Out, Manage key…) with a 28pt target. The padding is
/// inside the label, so the clickable area exceeds the glyphs without changing their style.
struct MuesliTextButton: View {
    let title: String
    let font: Font
    let color: Color
    let action: () -> Void
    @Environment(\.muesliZoomExempt) private var exempt
    @Environment(\.isEnabled) private var isEnabled
    private var m: MuesliMetrics { exempt ? .fixed : .live }

    init(_ title: String, font: Font = MuesliTheme.caption(), color: Color = MuesliTheme.textSecondary, action: @escaping () -> Void) {
        self.title = title
        self.font = font
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(font)
                .foregroundStyle(isEnabled ? color : MuesliTheme.textTertiary)
                .lineLimit(1)
                .padding(.horizontal, m.rem(6))
                .frame(minHeight: m.rem(28))
        }
        .buttonStyle(.muesli(.quiet))
        .fixedSize()
    }
}

